import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../data/models/income_entry.dart';
import '../data/models/wealth_entry.dart';
import 'zakat_calculator.dart';

/// Service for exporting data to CSV
class ExportService {
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  /// Export monthly income categories to CSV file and share
  static Future<void> exportToCSV(
    List<IncomeEntry> entries, {
    int reminderDays = ZakatCalculator.defaultReminderDays,
  }) async {
    // Create CSV data
    final List<List<dynamic>> rows = [
      // Header row
      [
        'Month',
        'Month Number',
        'Current Balance',
        'Currency',
        'Date First Received',
        'Last Updated',
        'Hawl Date',
        'Zakat Estimate (2.5%)',
        'Zakat Owed',
        'Zakat Paid',
        'Status',
        'Last Paid Date',
        'Notes',
      ],
    ];

    // Data rows
    final now = DateTime.now();
    for (final entry in entries) {
      rows.add([
        entry.monthName,
        entry.monthNumber.toString(),
        entry.currentBalance.toStringAsFixed(2),
        entry.currency.code,
        _dateFormat.format(entry.dateFirstReceived),
        _dateFormat.format(entry.lastUpdated),
        _dateFormat.format(entry.hawlDate),
        entry.zakatAmount.toStringAsFixed(2),
        entry.outstandingZakat.toStringAsFixed(2),
        entry.totalZakatPaid.toStringAsFixed(2),
        entry.outstandingZakat.toStringAsFixed(2),
        entry.totalZakatPaid.toStringAsFixed(2),
        entry.getStatus(now, reminderDays: reminderDays).label,
        entry.lastPaidAt != null ? _dateFormat.format(entry.lastPaidAt!) : '',
        entry.notes ?? '',
      ]);
    }

    // Convert to CSV string
    final csvString = const ListToCsvConverter().convert(rows);

    // Save to temporary file
    final directory = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final path = '${directory.path}/monthly_income_tracker_$timestamp.csv';
    final file = File(path);
    await file.writeAsString(csvString);

    // Share the file
    await Share.shareXFiles(
      [XFile(path)],
      subject: 'Monthly Income Tracker Export - $timestamp',
      text: 'Exported ${entries.length} monthly income categories',
    );
  }

  /// Export wealth entries to CSV file and share
  static Future<void> exportWealthToCSV(
    List<WealthEntry> entries, {
    int reminderDays = ZakatCalculator.defaultReminderDays,
  }) async {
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
        'Zakat Estimate (2.5%)',
        'Zakat Owed',
        'Zakat Paid',
        'Last Updated',
        'Status',
        'Last Paid Date',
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
        entry.getStatus(now, reminderDays: reminderDays).label,
        entry.lastPaidAt != null ? _dateFormat.format(entry.lastPaidAt!) : '',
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
}
