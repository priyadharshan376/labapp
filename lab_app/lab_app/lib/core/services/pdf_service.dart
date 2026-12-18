import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class PdfService {
  // Lab info — customize for your diagnostic lab
  static const String labName = 'LabCare Diagnostic Centre';
  static const String labAddress = 'Your Lab Address Here';
  static const String labPhone = 'Your Phone Number';
  static const String labEmail = 'your@email.com';

  static String _nonEmptyOrDash(dynamic value) {
    final s = value?.toString().trim() ?? '';
    return s.isEmpty ? '-' : s;
  }

  /// Builds PDF document bytes for a [TestResultModel] and [PatientModel].
  static Future<Uint8List> generateReportBytes({
    required TestResultModel result,
    required PatientModel patient,
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.blue800, thickness: 2),
          pw.SizedBox(height: 16),
          _buildPatientInfo(patient, result),
          pw.SizedBox(height: 20),
          pw.Divider(),
          pw.SizedBox(height: 16),
          _buildTestResults(result),
          pw.SizedBox(height: 20),
          if (result.technicianNotes != null &&
              result.technicianNotes!.trim().isNotEmpty)
            _buildNotes(result.technicianNotes!.trim()),
          pw.SizedBox(height: 30),
          pw.Divider(),
          pw.SizedBox(height: 10),
          _buildFooter(result),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generates a PDF report file in temp storage and opens the native share sheet.
  static Future<void> generateAndShareReport({
    required TestResultModel result,
    required PatientModel patient,
  }) async {
    final bytes = await generateReportBytes(result: result, patient: patient);
    final dir = await getTemporaryDirectory();
    final safeName = patient.name
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final file = File(
      '${dir.path}/report_${safeName.isEmpty ? 'patient' : safeName}.pdf',
    );
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Lab Report - ${patient.name} - ${result.testType}',
      text: 'Please find attached your lab report from $labName.',
    );
  }

  /// Opens the in-app print/PDF preview dialog.
  static Future<void> previewReport({
    required TestResultModel result,
    required PatientModel patient,
    required BuildContext context,
  }) async {
    await Printing.layoutPdf(
      onLayout: (format) => generateReportBytes(
        result: result,
        patient: patient,
        format: format,
      ),
    );
  }

  static pw.Widget _buildHeader() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                labName,
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                labAddress,
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
              pw.Text(
                'Phone: $labPhone',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
              pw.Text(
                'Email: $labEmail',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: const pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Text(
            'LAB\nREPORT',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPatientInfo(
    PatientModel patient,
    TestResultModel result,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy');
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: const pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'PATIENT INFORMATION',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            children: [
              pw.Expanded(
                child: _infoRow('Name', _nonEmptyOrDash(patient.name)),
              ),
              pw.Expanded(
                child: _infoRow('Age', '${patient.age} years'),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _infoRow('Gender', _nonEmptyOrDash(patient.gender)),
              ),
              pw.Expanded(
                child: _infoRow(
                  'Blood Group',
                  _nonEmptyOrDash(patient.bloodGroup),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _infoRow('Phone', _nonEmptyOrDash(patient.phone)),
              ),
              pw.Expanded(
                child: _infoRow('Test', _nonEmptyOrDash(result.testType)),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _infoRow(
                  'Collected On',
                  dateFmt.format(result.collectedAt),
                ),
              ),
              pw.Expanded(
                child: _infoRow(
                  'Reported On',
                  result.reportedAt != null
                      ? dateFmt.format(result.reportedAt!)
                      : 'Pending',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildTestResults(TestResultModel result) {
    if (result.values.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(16),
        child: pw.Text(
          'No test values recorded.',
          style: const pw.TextStyle(color: PdfColors.grey600),
        ),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'TEST RESULTS',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue800,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: PdfColors.blue800,
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text(
                  'Parameter',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'Result',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 1,
                child: pw.Text(
                  'Unit',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'Normal Range',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...result.values.entries.toList().asMap().entries.map((entry) {
          final i = entry.key;
          final e = entry.value;
          final raw = e.value;
          final data = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{'value': raw};
          return pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: i.isEven ? PdfColors.grey50 : PdfColors.white,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(e.key, style: const pw.TextStyle(fontSize: 11)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    _nonEmptyOrDash(data['value']),
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    _nonEmptyOrDash(data['unit']),
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    _nonEmptyOrDash(data['range']),
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  static pw.Widget _buildNotes(String notes) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.orange300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        color: PdfColors.orange50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'TECHNICIAN NOTES',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.orange800,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(notes, style: const pw.TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(TestResultModel result) {
    final cleanId = result.id.trim();
    final reportId = cleanId.isEmpty
        ? 'N/A'
        : (cleanId.length >= 8 ? cleanId.substring(0, 8) : cleanId)
            .toUpperCase();
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Report ID: $reportId',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
        ),
        pw.Text(
          'Generated by $labName',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              height: 40,
              width: 120,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey400),
                ),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Authorized Signatory',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
      ],
    );
  }
}
