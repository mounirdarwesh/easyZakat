import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../data/models/income_entry.dart';
import '../data/models/wealth_entry.dart';
import '../data/models/enums.dart';

/// Service for exporting data to CSV
class ExportService {
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  /// Export entries to CSV file and share
  static Future<void> exportToCSV(List<IncomeEntry> entries) async {
    // Create CSV data
    final List<List<dynamic>> rows = [
      // Header row
      [
        'Date Received',
        'Type',
        'Amount',
        'Currency',
        'Hawl Date',
        'Zakat Amount (2.5%)',
        'Status',
        'Paid Date',
        'Notes',
      ],
    ];

    // Data rows
    final now = DateTime.now();
    for (final entry in entries) {
      rows.add([
        _dateFormat.format(entry.dateReceived),
        entry.type.label,
        entry.amount.toStringAsFixed(2),
        entry.currency.code,
        _dateFormat.format(entry.hawlDate),
        entry.zakatAmount.toStringAsFixed(2),
        entry.getStatus(now).label,
        entry.paidAt != null ? _dateFormat.format(entry.paidAt!) : '',
        entry.notes ?? '',
      ]);
    }

    // Convert to CSV string
    final csvString = const ListToCsvConverter().convert(rows);

    // Save to temporary file
    final directory = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final path = '${directory.path}/zakat_tracker_$timestamp.csv';
    final file = File(path);
    await file.writeAsString(csvString);

    // Share the file
    await Share.shareXFiles(
      [XFile(path)],
      subject: 'Zakat Tracker Export - $timestamp',
      text: 'Exported ${entries.length} income entries',
    );
  }

  /// Export wealth entries to CSV file and share
  static Future<void> exportWealthToCSV(List<WealthEntry> entries) async {
    // Create CSV data
    final List<List<dynamic>> rows = [
      // Header row
      [
        'Asset Name',
        'Type',
        'Current Balance',
        'Currency',
        'Date Acquired',
        'Hawl Date',
        'Zakat Amount (2.5%)',
        'Last Updated',
        'Status',
        'Paid Date',
        'Notes',
      ],
    ];

    // Data rows
    final now = DateTime.now();
    for (final entry in entries) {
      rows.add([
        entry.name,
        entry.type.label,
        entry.currentBalance.toStringAsFixed(2),
        entry.currency.code,
        _dateFormat.format(entry.dateAcquired),
        _dateFormat.format(entry.hawlDate),
        entry.zakatAmount.toStringAsFixed(2),
        _dateFormat.format(entry.lastUpdated),
        entry.getStatus(now).label,
        entry.paidAt != null ? _dateFormat.format(entry.paidAt!) : '',
        entry.notes ?? '',
      ]);
    }

    // Convert to CSV string
    final csvString = const ListToCsvConverter().convert(rows);

    // Save to temporary file
    final directory = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final path = '${directory.path}/wealth_tracker_$timestamp.csv';
    final file = File(path);
    await file.writeAsString(csvString);

    // Share the file
    await Share.shareXFiles(
      [XFile(path)],
      subject: 'Wealth Tracker Export - $timestamp',
      text: 'Exported ${entries.length} wealth assets',
    );
  }

  /// Get export summary text
  static String getExportSummary(List<IncomeEntry> entries) {
    final now = DateTime.now();
    int due = 0;
    int soon = 0;
    int paid = 0;
    int notDue = 0;

    for (final entry in entries) {
      switch (entry.getStatus(now)) {
        case EntryStatus.due:
          due++;
          break;
        case EntryStatus.soon:
          soon++;
          break;
        case EntryStatus.paid:
          paid++;
          break;
        case EntryStatus.notDue:
          notDue++;
          break;
      }
    }

    return '''
Total Entries: ${entries.length}
Due Now: $due
Due Soon: $soon
Not Due: $notDue
Paid: $paid
''';
  }
}
