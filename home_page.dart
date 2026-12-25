import 'dart:io';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'auth_page.dart';
import 'firebase_options.dart';
import 'docx_export.dart';
import 'pdf_native.dart';
import 'usage_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  UsageInfo? usage; bool working = false, firebaseReady = false;
  String status = 'اختر أداة للبدء';
  @override void initState() { super.initState(); _initFirebase(); }
  Future<void> _initFirebase() async {
    try { await Firebase.initializeApp(options: DefaultFirebaseOptions.android); firebaseReady = true;
      if (FirebaseAuth.instance.currentUser != null) await _refresh();
    } catch (_) {}
    if (mounted) setState(() {});
  }
  Future<void> _refresh() async {
    try { usage = await UsageService().status(); } catch (_) {}
    if (mounted) setState(() {});
  }
  Future<List<PlatformFile>?> _pick({bool multiple = false, List<String>? ext}) async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: multiple,
      type: ext == null ? FileType.any : FileType.custom, allowedExtensions: ext);
    return r?.files;
  }
  Future<String> _out(String name) async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/DocuFacile'); await dir.create(recursive: true);
    return '${dir.path}/$name';
  }
  String _id() => '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1<<32)}';
  void _msg(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  Future<bool> _gate() async {
    if (!firebaseReady) { _msg('الحسابات تحتاج إعداد Firebase أولاً.'); return false; }
    if (FirebaseAuth.instance.currentUser == null) {
      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const AuthPage()));
      if (ok != true) return false;
    }
    await _refresh();
    if (usage != null && !usage!.allowed) { _msg('انتهت التحويلات المجانية الخمسة. يلزم اشتراك.'); return false; }
    if (usage == null) { _msg('تعذر التحقق من رصيدك. تحقق من الإنترنت.'); return false; }
    return true;
  }
  Future<void> _run(String type, Future<String?> Function() task) async {
    if (working || !await _gate()) return;
    setState(() { working = true; status = 'جارٍ التنفيذ...'; });
    try {
      final path = await task();
      if (path == null) return;
      final f = File(path);
      if (!await f.exists() || await f.length() == 0) throw Exception('لم يتم إنشاء ملف صالح.');
      usage = await UsageService().recordSuccess(_id(), type);
      setState(() => status = 'اكتملت العملية: ${f.uri.pathSegments.last}');
      _msg('تم إنشاء الملف بنجاح');
      await Share.shareXFiles([XFile(path)]);
    } catch (e) { _msg('تعذرت العملية: $e'); }
    finally { if (mounted) setState(() => working = false); }
  }
  Future<void> _merge() => _run('merge_pdf', () async {
    final fs = await _pick(multiple: true, ext: ['pdf']); if (fs == null || fs.length < 2) return null;
    return PdfNative.merge(fs.map((f) => f.path!).toList(), await _out('merged_${DateTime.now().millisecondsSinceEpoch}.pdf'));
  });
  Future<void> _rotate() => _run('rotate_pdf', () async {
    final fs = await _pick(ext: ['pdf']); if (fs == null) return null;
    return PdfNative.rotate(fs.single.path!, await _out('rotated_${DateTime.now().millisecondsSinceEpoch}.pdf'), 90);
  });
  Future<void> _split() => _run('split_pdf', () async {
    final fs = await _pick(ext: ['pdf']); if (fs == null) return null;
    final n = await PdfNative.pageCount(fs.single.path!);
    final c = TextEditingController(text: '1');
    final page = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('استخراج صفحة'), content: TextField(controller: c, keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: 'رقم الصفحة من 1 إلى $n')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
      FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)), child: const Text('موافق')]));
    if (page == null || page < 1 || page > n) return null;
    final d = await getApplicationDocumentsDirectory();
    return PdfNative.split(fs.single.path!, d.path, page);
  });
  Future<void> _imagesPdf() => _run('images_to_pdf', () async {
    final fs = await _pick(multiple: true, ext: ['jpg','jpeg','png']); if (fs == null || fs.isEmpty) return null;
    return PdfNative.imagesToPdf(fs.map((f) => f.path!).toList(), await _out('images_${DateTime.now().millisecondsSinceEpoch}.pdf'));
  });
  Future<void> _pdfImages(String format) => _run('pdf_to_$format', () async {
    final fs = await _pick(ext: ['pdf']); if (fs == null) return null;
    final d = await getApplicationDocumentsDirectory();
    final paths = await PdfNative.pdfToImages(fs.single.path!, d.path, format, 150);
    return paths.isEmpty ? null : paths.first;
  });
  Future<void> _word() => _run('pdf_to_word', () async {
    final fs = await _pick(ext: ['pdf']); if (fs == null) return null;
    final text = await PdfNative.extractText(fs.single.path!);
    if (text.trim().isEmpty) throw Exception('لا يوجد نص قابل للاستخراج. قد يحتاج الملف إلى OCR.');
    return (await DocxExport.fromText(text, await _out('word_${DateTime.now().millisecondsSinceEpoch}.docx'))).path;
  });
  Future<void> _normalize() => _run('normalize_pdf', () async {
    final fs = await _pick(ext: ['pdf']); if (fs == null) return null;
    return PdfNative.rotate(fs.single.path!, await _out('saved_${DateTime.now().millisecondsSinceEpoch}.pdf'), 0);
  });
  Future<void> _account() async {
    if (!firebaseReady) { _msg('إعداد Firebase مطلوب لتفعيل الحساب.'); return; }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthPage()));
    await _refresh();
  }
  @override Widget build(BuildContext context) {
    final user = firebaseReady ? FirebaseAuth.instance.currentUser : null;
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(title: const Text('DocuFacile'), actions: [
        IconButton(onPressed: _account, icon: const Icon(Icons.account_circle))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('PDF Editor & Converter', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5), Text(user?.email ?? 'سجّل الدخول لربط رصيدك بحسابك'),
          const SizedBox(height: 8),
          Text(usage == null ? 'الرصيد: يحتاج تسجيل الدخول والاتصال بالخادم' :
            usage!.premium ? 'اشتراك نشط' : 'المجاني المتبقي: ${usage!.remaining} من 5'),
        ]))),
        if (working) const LinearProgressIndicator(),
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(status)),
        GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.65, mainAxisSpacing: 10, crossAxisSpacing: 10, children: [
          _tool('دمج PDF', Icons.merge_type, _merge),
          _tool('تقسيم PDF', Icons.content_cut, _split),
          _tool('إعادة حفظ PDF', Icons.save, _normalize),
          _tool('تدوير PDF', Icons.rotate_right, _rotate),
          _tool('PDF إلى Word', Icons.description, _word),
          _tool('PDF إلى JPG', Icons.image, () => _pdfImages('jpg')),
          _tool('PDF إلى PNG', Icons.image_outlined, () => _pdfImages('png')),
          _tool('صور إلى PDF', Icons.picture_as_pdf, _imagesPdf),
        ]),
        const SizedBox(height: 12),
        const Text('PDF إلى Word يستخرج النص إلى DOCX قابل للتحرير، لكنه لا يحافظ بالضرورة على تخطيط الصفحات والجداول والصور.'),
        const Text('المعالجة محلية. يلزم الإنترنت لتسجيل الدخول والتحقق من رصيد الاستخدام.'),
      ]),
    ));
  }
  Widget _tool(String title, IconData icon, VoidCallback action) => FilledButton.tonal(
    onPressed: working ? null : action, child: Column(mainAxisAlignment: MainAxisAlignment.center,
    children: [Icon(icon, size: 25), const SizedBox(height: 6), Text(title, textAlign: TextAlign.center)]));
}
