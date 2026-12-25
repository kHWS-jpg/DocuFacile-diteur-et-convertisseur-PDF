import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';

/// Creates a genuine editable DOCX from extracted PDF text.
/// Original page layout, tables, fonts and images are not retained.
class DocxExport {
  static Future<File> fromText(String text, String outputPath) async {
    final paragraphs = text.split(RegExp(r'\r?\n')).map((line) {
      final safe = const HtmlEscape().convert(line);
      return '<w:p><w:r><w:t xml:space="preserve">$safe</w:t></w:r></w:p>';
    }).join();
    final document = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:body>$paragraphs<w:sectPr/></w:body></w:document>';
    final contentTypes = '<?xml version="1.0" encoding="UTF-8"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '</Types>';
    final rels = '<?xml version="1.0" encoding="UTF-8"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';
    final a = Archive();
    void add(String name, String value) {
      final bytes = utf8.encode(value);
      a.addFile(ArchiveFile(name, bytes.length, bytes));
    }
    add('[Content_Types].xml', contentTypes);
    add('_rels/.rels', rels);
    add('word/document.xml', document);
    final bytes = ZipEncoder().encode(a);
    if (bytes == null) throw Exception('تعذر إنشاء ملف Word');
    final f = File(outputPath);
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }
}
