import 'package:flutter/services.dart';
class PdfNative {
  static const _channel = MethodChannel('com.docufacile/pdf');
  static Future<int> pageCount(String path) async =>
    (await _channel.invokeMethod<int>('pageCount', {'path': path})) ?? 0;
  static Future<String> merge(List<String> paths, String output) async =>
    (await _channel.invokeMethod<String>('merge', {'paths': paths, 'output': output}))!;
  static Future<String> rotate(String path, String output, int degrees) async =>
    (await _channel.invokeMethod<String>('rotate', {'path': path, 'output': output, 'degrees': degrees}))!;
  static Future<String> split(String path, String outputDir, int page) async =>
    (await _channel.invokeMethod<String>('split', {'path': path, 'outputDir': outputDir, 'page': page}))!;
  static Future<String> imagesToPdf(List<String> paths, String output) async =>
    (await _channel.invokeMethod<String>('imagesToPdf', {'paths': paths, 'output': output}))!;
  static Future<List<String>> pdfToImages(String path, String outputDir, String format, int dpi) async {
    final r = await _channel.invokeMethod<List<dynamic>>('pdfToImages',
      {'path': path, 'outputDir': outputDir, 'format': format, 'dpi': dpi});
    return (r ?? const []).cast<String>();
  }
  static Future<String> extractText(String path) async =>
    (await _channel.invokeMethod<String>('extractText', {'path': path})) ?? '';
}
