import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pdfrx/pdfrx.dart';

/// Extracts plain text from all pages of a PDF using PDFium.
Future<String> pdfText(Uint8List bytes) async {
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(bytes, sourceName: 'report.pdf');
  try {
    final buf = StringBuffer();
    for (final page in doc.pages) {
      final t = await page.loadText();
      if (t != null) buf.writeln(t.fullText);
    }
    return buf.toString();
  } finally {
    await doc.dispose();
  }
}

/// Lets the user pick a PDF and returns its text, or null if cancelled.
Future<String?> pickPdfText() async {
  final f = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (f == null) return null;
  return pdfText(await f.readAsBytes());
}
