import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';
import 'performance_service.dart';

/// PDFReportService - Generates monthly performance reports as PDF
class PDFReportService {
  final PerformanceService _performanceService = PerformanceService();

  /// Generate and save monthly PDF report
  /// Returns file path on success, null on failure
  Future<String?> generateMonthlyReport({
    required String employeeId,
    required String employeeName,
    required DateTime month,
  }) async {
    try {
      // Request storage permission (Android 13+ uses different permissions)
      if (Platform.isAndroid) {
        final PermissionStatus status = await Permission.storage.request();
        if (!status.isGranted) {
          // Try manage external storage for Android 11+
          final PermissionStatus manageStorage = await Permission.manageExternalStorage.request();
          if (!manageStorage.isGranted) {
            // Still try to save - might work without permission in some cases
          }
        }
      }

      // Get performance metrics
      final Map<String, dynamic> metrics = await _performanceService.getMonthlyPerformanceMetrics(
        employeeId,
        month,
      );

      // Create PDF document
      final pw.Document pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (pw.Context context) {
            return <pw.Widget>[
              // Header
              pw.Header(
                level: 0,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Text(
                      'Monthly Performance Report',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      DateFormat('MMMM yyyy').format(month),
                      style: const pw.TextStyle(fontSize: 14),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Employee: $employeeName',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.Divider(),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // Performance Overview
              pw.Header(
                level: 1,
                child: pw.Text(
                  'Performance Overview',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 12),

              // Metrics Grid
              pw.Table(
                border: pw.TableBorder.all(),
                children: <pw.TableRow>[
                  _buildTableRow('Attendance Days', '${metrics['attendanceDays']}'),
                  _buildTableRow('Leave Days Taken', '${metrics['leaveDays']}'),
                  _buildTableRow('Tasks Completed', '${metrics['tasksCompleted']}'),
                  _buildTableRow('Task Completion Rate', '${(metrics['taskPercentage'] as double).toStringAsFixed(1)}%'),
                  _buildTableRow('Attendance Rate', '${(metrics['attendanceRate'] as double).toStringAsFixed(1)}%'),
                  _buildTableRow('Leave Balance', '${metrics['leaveBalance']} days'),
                  _buildTableRow('Impact Points', '${metrics['impactPoints']}'),
                ],
              ),

              pw.SizedBox(height: 30),

              // Detailed Sections
              pw.Header(
                level: 1,
                child: pw.Text(
                  'Detailed Summary',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 12),

              // Attendance Summary
              pw.Paragraph(
                text: 'Attendance: ${metrics['attendanceDays']} approved attendance days this month.',
              ),

              pw.SizedBox(height: 8),

              // Leave Summary
              pw.Paragraph(
                text: 'Leave: ${metrics['leaveDays']} days of approved leave taken. Remaining balance: ${metrics['leaveBalance']} days.',
              ),

              pw.SizedBox(height: 8),

              // Task Summary
              pw.Paragraph(
                text: 'Tasks: ${metrics['tasksCompleted']} tasks completed with ${(metrics['taskPercentage'] as double).toStringAsFixed(1)}% completion rate.',
              ),

              pw.SizedBox(height: 8),

              // Impact Points Summary
              pw.Paragraph(
                text: 'Impact Points: ${metrics['impactPoints']} points earned based on productivity metrics.',
              ),

              pw.SizedBox(height: 30),

              // Footer
              pw.Divider(),
              pw.SizedBox(height: 8),
              pw.Text(
                'Generated on: ${DateFormat('MMMM dd, yyyy HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 10),
                textAlign: pw.TextAlign.center,
              ),
            ];
          },
        ),
      );

      // Save PDF to Downloads folder
      final Directory? downloadsDir = await _getDownloadsDirectory();
      if (downloadsDir == null) {
        // Fallback to app documents directory
        final Directory appDocDir = await getApplicationDocumentsDirectory();
        final String fileName = 'performance_report_${DateFormat('yyyy_MM').format(month)}.pdf';
        final File file = File('${appDocDir.path}/$fileName');
        await file.writeAsBytes(await pdf.save());
        return file.path;
      }

      final String fileName = 'performance_report_${DateFormat('yyyy_MM').format(month)}.pdf';
      final File file = File('${downloadsDir.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      return file.path;
    } catch (e) {
      return null;
    }
  }

  pw.TableRow _buildTableRow(String label, String value) {
    return pw.TableRow(
      children: <pw.Widget>[
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  /// Get Downloads directory (platform-specific)
  Future<Directory?> _getDownloadsDirectory() async {
    if (Platform.isAndroid) {
      // For Android, use external storage
      final Directory? externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        // Navigate to Downloads folder
        final String downloadsPath = externalDir.path.replaceAll('/Android/data/com.example.ngo_app/files', '/Download');
        final Directory downloadsDir = Directory(downloadsPath);
        if (!downloadsDir.existsSync()) {
          downloadsDir.createSync(recursive: true);
        }
        return downloadsDir;
      }
    } else if (Platform.isIOS) {
      // For iOS, use app documents directory
      return await getApplicationDocumentsDirectory();
    }
    return null;
  }
}

