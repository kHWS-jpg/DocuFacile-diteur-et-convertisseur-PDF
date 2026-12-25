package com.docufacile.app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.multipdf.PDFMergerUtility
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import java.io.File
import java.io.FileOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    PDFBoxResourceLoader.init(applicationContext)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.docufacile/pdf")
      .setMethodCallHandler { call, result ->
        try {
          when (call.method) {
            "pageCount" -> {
              val d = PDDocument.load(File(call.argument<String>("path")!!))
              val n = d.numberOfPages; d.close(); result.success(n)
            }
            "extractText" -> {
              val d = PDDocument.load(File(call.argument<String>("path")!!))
              val t = PDFTextStripper().getText(d); d.close(); result.success(t)
            }
            "merge" -> {
              val merger = PDFMergerUtility()
              call.argument<List<String>>("paths")!!.forEach { merger.addSource(it) }
              val out = call.argument<String>("output")!!
              merger.destinationFileName = out; merger.mergeDocuments(null); result.success(out)
            }
            "rotate" -> {
              val d = PDDocument.load(File(call.argument<String>("path")!!))
              val deg = call.argument<Int>("degrees") ?: 90
              for (p in d.pages) p.rotation = (p.rotation + deg + 360) % 360
              val out = call.argument<String>("output")!!
              d.save(out); d.close(); result.success(out)
            }
            "split" -> {
              val d = PDDocument.load(File(call.argument<String>("path")!!))
              val page = call.argument<Int>("page")!!
              if (page < 1 || page > d.numberOfPages) throw IllegalArgumentException("Invalid page")
              val out = File(call.argument<String>("outputDir")!!, "page_${page}_${System.currentTimeMillis()}.pdf").absolutePath
              val one = PDDocument(); one.importPage(d.getPage(page - 1)); one.save(out)
              one.close(); d.close(); result.success(out)
            }
            "imagesToPdf" -> {
              val d = PDDocument()
              call.argument<List<String>>("paths")!!.forEach { path ->
                val bmp = BitmapFactory.decodeFile(path) ?: throw IllegalArgumentException("Invalid image")
                val page = PDPage(PDRectangle(bmp.width.toFloat(), bmp.height.toFloat()))
                d.addPage(page)
                val image = LosslessFactory.createFromImage(d, bmp)
                val stream = com.tom_roush.pdfbox.pdmodel.PDPageContentStream(d, page)
                stream.drawImage(image, 0f, 0f, bmp.width.toFloat(), bmp.height.toFloat())
                stream.close(); bmp.recycle()
              }
              val out = call.argument<String>("output")!!
              d.save(out); d.close(); result.success(out)
            }
            "pdfToImages" -> {
              val path = call.argument<String>("path")!!
              val dir = File(call.argument<String>("outputDir")!!, "DocuFacileExports"); dir.mkdirs()
              val fmt = call.argument<String>("format") ?: "jpg"
              val dpi = (call.argument<Int>("dpi") ?: 150).coerceIn(72, 300)
              val fd = ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
              val renderer = PdfRenderer(fd); val outputs = mutableListOf<String>()
              for (i in 0 until renderer.pageCount) {
                val page = renderer.openPage(i); val scale = dpi / 72f
                val bmp = Bitmap.createBitmap((page.width*scale).toInt().coerceAtLeast(1),
                  (page.height*scale).toInt().coerceAtLeast(1), Bitmap.Config.ARGB_8888)
                bmp.eraseColor(android.graphics.Color.WHITE)
                page.render(bmp, null, Matrix(), PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                val out = File(dir, "page_${i+1}_${System.currentTimeMillis()}.$fmt")
                FileOutputStream(out).use { stream ->
                  bmp.compress(if (fmt == "png") Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, 92, stream)
                }
                outputs.add(out.absolutePath); bmp.recycle(); page.close()
              }
              renderer.close(); fd.close(); result.success(outputs)
            }
            else -> result.notImplemented()
          }
        } catch (e: Exception) { result.error("PDF_ERROR", e.message, null) }
      }
  }
}
