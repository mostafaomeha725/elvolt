import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import '../models/models.dart';

class ExportService {
  Future<File> saveBytesAsFile(Uint8List bytes, String filename,
      {String? subFolder}) async {
    final directory = await _exportDirectory();
    final targetDir = subFolder == null
        ? directory
        : Directory('${directory.path}/$subFolder');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final file = File('${targetDir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<Directory> _exportDirectory() async {
    if (Platform.isAndroid) {
      final external = await getExternalStorageDirectory();
      if (external != null) {
        return Directory('${external.path}/CenterAppExports');
      }
    }
    if (Platform.isIOS) {
      final documents = await getApplicationDocumentsDirectory();
      return Directory('${documents.path}/CenterAppExports');
    }

    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/CenterAppExports');
  }

  Future<Uint8List> createStudentBarcodesPdf(List<Student> students) async {
    final pdf = pw.Document();
    // load fonts to correctly render Arabic text
    final ttf = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
    final ttfBold = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
    final regularFont = pw.Font.ttf(ttf);
    final boldFont = pw.Font.ttf(ttfBold);

    // chunk students so each page contains 16 cards (4 columns x 4 rows)
    final studentChunks = <List<Student>>[];
    for (var i = 0; i < students.length; i += 16) {
      studentChunks.add(students.sublist(i, min(i + 16, students.length)));
    }

    for (final chunk in studentChunks) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (context) {
            return pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('باركودات الطلبة',
                      style: pw.TextStyle(font: boldFont, fontSize: 20)),
                  pw.SizedBox(height: 14),
                  pw.Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: chunk
                        .map((s) =>
                            _buildStudentQrCard(s, regularFont, boldFont))
                        .toList(),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  pw.Widget _buildStudentQrCard(
      Student student, pw.Font regular, pw.Font bold) {
    return pw.Container(
      width: 130,
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: student.id,
            width: 80,
            height: 80,
          ),
          pw.SizedBox(height: 6),
          pw.Text(student.name, style: pw.TextStyle(font: bold, fontSize: 11)),
          pw.Text(student.groupName,
              style: pw.TextStyle(
                  font: regular, fontSize: 9, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text('ID: ${student.id}',
              style: pw.TextStyle(
                  font: regular, fontSize: 8, color: PdfColors.grey600)),
        ],
      ),
    );
  }
}
