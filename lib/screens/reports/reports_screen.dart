import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/site_model.dart';
import '../../models/attendance_model.dart';
import '../../providers/core_providers.dart';

/// Reports hub. Each tile generates a specific report as a PDF or an
/// Excel file, then opens the native share sheet so the user can save
/// it, print it, or send it on. Every report reads straight from the
/// live repositories, so it always reflects current Firestore data.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = <(String, List<(String, IconData, VoidCallback)>)>[
      (
        'Expenses',
        [
          ('Site Expense Report (PDF)', Icons.picture_as_pdf_outlined, () => _generateExpensePdf(context, ref)),
          ('Site Expense Report (Excel)', Icons.grid_on_outlined, () => _generateExpenseExcel(context, ref)),
        ],
      ),
      (
        'Payments',
        [
          ('Payment Report (PDF)', Icons.picture_as_pdf_outlined, () => _generatePaymentPdf(context, ref)),
          ('Payment Report (Excel)', Icons.grid_on_outlined, () => _generatePaymentExcel(context, ref)),
        ],
      ),
      (
        'Labor',
        [
          ('All Labors List (PDF)', Icons.picture_as_pdf_outlined, () => _generateLaborListPdf(context, ref)),
          ('All Labors List (Excel)', Icons.grid_on_outlined, () => _generateLaborListExcel(context, ref)),
        ],
      ),
      (
        'Sites',
        [
          ('All Sites List (PDF)', Icons.picture_as_pdf_outlined, () => _generateSiteListPdf(context, ref)),
          ('All Sites List (Excel)', Icons.grid_on_outlined, () => _generateSiteListExcel(context, ref)),
          ('Labors Assigned to a Site (PDF)', Icons.picture_as_pdf_outlined,
              () => _generateAssignedLaborsPdf(context, ref)),
          ('Labors Assigned to a Site (Excel)', Icons.grid_on_outlined,
              () => _generateAssignedLaborsExcel(context, ref)),
        ],
      ),
      (
        'Attendance',
        [
          ('Site Attendance Report (Excel — Daily/Weekly/Summary, custom date range)',
              Icons.event_note_outlined, () => _generateSiteAttendanceExcel(context, ref)),
        ],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final section in sections) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 4),
              child: Text(section.$1,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            ),
            for (final tile in section.$2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Icon(tile.$2, color: AppColors.primary),
                    title: Text(tile.$1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: tile.$3,
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  // ===========================================================
  // Shared helpers
  // ===========================================================

  /// The `pdf` package's default base-14 fonts (Helvetica etc.) don't
  /// contain the ₹ glyph — or several other common symbols like an
  /// em dash — so those render as a hollow "tofu" box. Every PDF
  /// report instead uses these bundled Noto Sans fonts, which do
  /// contain ₹. Loaded once and cached, since the font bytes don't
  /// change between reports.
  static pw.ThemeData? _cachedPdfTheme;

  Future<pw.ThemeData> _pdfTheme() async {
    final cached = _cachedPdfTheme;
    if (cached != null) return cached;
    final regularBytes = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final boldBytes = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
    final theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(regularBytes),
      bold: pw.Font.ttf(boldBytes),
    );
    _cachedPdfTheme = theme;
    return theme;
  }

  /// Standard PDF page header used by every report.
  pw.Widget _pdfHeader(String title) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(AppStrings.companyName,
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Text(Formatters.date(DateTime.now())),
            ],
          ),
          pw.Text(title, style: const pw.TextStyle(fontSize: 14)),
          pw.Divider(),
        ],
      );

  pw.Widget _pdfFooter(pw.Context ctx) => pw.Text(
        'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
      );

  Future<void> _sharePdf(pw.Document doc, String filename) async {
    await Printing.sharePdf(bytes: await doc.save(), filename: filename);
  }

  Future<void> _shareExcel(xls.Excel excel, String filename) async {
    final bytes = excel.encode();
    if (bytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: filename);
  }

  /// Lets the user pick a Site from a simple searchless list dialog.
  /// Returns null if they cancel or if there are no sites yet.
  Future<SiteModel?> _pickSite(BuildContext context, WidgetRef ref) async {
    final sites = await ref.read(siteRepositoryProvider).streamAll().first;
    if (sites.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No sites found yet.')));
      }
      return null;
    }
    if (!context.mounted) return null;
    return showDialog<SiteModel>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Select Site'),
        children: [
          for (final s in sites)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, s),
              child: Text('${s.siteName} (${s.siteCode})'),
            ),
        ],
      ),
    );
  }

  /// Lets the user pick an arbitrary "from date – to date" range via
  /// the native date-range picker. Work weeks don't always start on a
  /// Monday (or line up with calendar months), so reports are built
  /// from whatever range the user actually selects rather than a
  /// fixed month/weekday boundary.
  Future<({DateTime start, DateTime end})?> _pickDateRange(BuildContext context) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: DateTimeRange(start: now.subtract(const Duration(days: 6)), end: now),
      helpText: 'Select attendance date range',
      saveText: 'Use range',
    );
    if (range == null) return null;
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59);
    return (start: start, end: end);
  }

  // ===========================================================
  // Expense reports (existing)
  // ===========================================================

  Future<void> _generateExpensePdf(BuildContext context, WidgetRef ref) async {
    final expenses = await ref.read(expenseRepositoryProvider).streamAll().first;
    final total = expenses.fold<double>(0, (s, e) => s + e.amount);

    final doc = pw.Document(theme: await _pdfTheme());
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (ctx) => _pdfHeader('Site Expense Report'),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Site', 'Category', 'Description', 'Amount'],
            data: expenses
                .map((e) => [
                      Formatters.date(e.date),
                      e.siteName,
                      e.category,
                      e.description,
                      Formatters.currency(e.amount),
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total: ${Formatters.currency(total)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 40),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(children: [pw.SizedBox(width: 140, child: pw.Divider()), pw.Text('Prepared By')]),
              pw.Column(children: [pw.SizedBox(width: 140, child: pw.Divider()), pw.Text('Authorized Signature')]),
            ],
          ),
        ],
        footer: _pdfFooter,
      ),
    );

    await _sharePdf(doc, 'site_expense_report.pdf');
  }

  Future<void> _generateExpenseExcel(BuildContext context, WidgetRef ref) async {
    final expenses = await ref.read(expenseRepositoryProvider).streamAll().first;

    final excel = xls.Excel.createExcel();
    final sheet = excel['Expenses'];
    sheet.appendRow([
      xls.TextCellValue('Date'),
      xls.TextCellValue('Site'),
      xls.TextCellValue('Category'),
      xls.TextCellValue('Description'),
      xls.TextCellValue('Amount'),
      xls.TextCellValue('Paid By'),
    ]);
    for (final e in expenses) {
      sheet.appendRow([
        xls.TextCellValue(Formatters.date(e.date)),
        xls.TextCellValue(e.siteName),
        xls.TextCellValue(e.category),
        xls.TextCellValue(e.description),
        xls.DoubleCellValue(e.amount),
        xls.TextCellValue(e.paidBy),
      ]);
    }
    excel.delete('Sheet1');
    await _shareExcel(excel, 'site_expenses.xlsx');
  }

  // ===========================================================
  // Payment reports
  // ===========================================================

  Future<void> _generatePaymentPdf(BuildContext context, WidgetRef ref) async {
    final payments = await ref.read(paymentRepositoryProvider).streamAll().first;
    final totalPaid = payments.fold<double>(0, (s, p) => s + p.paidAmount);
    final totalPending = payments.fold<double>(0, (s, p) => s + p.pendingAmount);

    final doc = pw.Document(theme: await _pdfTheme());
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (ctx) => _pdfHeader('Payment Report'),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Paid Date', 'Labor', 'Period', 'Days', 'Net', 'Paid', 'Pending', 'Mode'],
            data: payments
                .map((p) => [
                      Formatters.date(p.paidDate),
                      p.laborName,
                      '${Formatters.date(p.periodStart)} - ${Formatters.date(p.periodEnd)}',
                      p.attendanceDays.toString(),
                      Formatters.currency(p.netAmount),
                      Formatters.currency(p.paidAmount),
                      Formatters.currency(p.pendingAmount),
                      p.paymentMode,
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Total Paid: ${Formatters.currency(totalPaid)}   |   Total Pending: ${Formatters.currency(totalPending)}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
        footer: _pdfFooter,
      ),
    );

    await _sharePdf(doc, 'payment_report.pdf');
  }

  Future<void> _generatePaymentExcel(BuildContext context, WidgetRef ref) async {
    final payments = await ref.read(paymentRepositoryProvider).streamAll().first;

    final excel = xls.Excel.createExcel();
    final sheet = excel['Payments'];
    sheet.appendRow([
      xls.TextCellValue('Paid Date'),
      xls.TextCellValue('Labor'),
      xls.TextCellValue('Period Start'),
      xls.TextCellValue('Period End'),
      xls.TextCellValue('Attendance Days'),
      xls.TextCellValue('Daily Wage'),
      xls.TextCellValue('Gross Amount'),
      xls.TextCellValue('Advance Deduction'),
      xls.TextCellValue('Net Amount'),
      xls.TextCellValue('Previous Balance Due'),
      xls.TextCellValue('Paid Amount'),
      xls.TextCellValue('Pending Amount'),
      xls.TextCellValue('Payment Mode'),
      xls.TextCellValue('Notes'),
    ]);
    for (final p in payments) {
      sheet.appendRow([
        xls.TextCellValue(Formatters.date(p.paidDate)),
        xls.TextCellValue(p.laborName),
        xls.TextCellValue(Formatters.date(p.periodStart)),
        xls.TextCellValue(Formatters.date(p.periodEnd)),
        xls.DoubleCellValue(p.attendanceDays),
        xls.DoubleCellValue(p.dailyWage),
        xls.DoubleCellValue(p.grossAmount),
        xls.DoubleCellValue(p.advanceDeduction),
        xls.DoubleCellValue(p.netAmount),
        xls.DoubleCellValue(p.previousBalanceDue),
        xls.DoubleCellValue(p.paidAmount),
        xls.DoubleCellValue(p.pendingAmount),
        xls.TextCellValue(p.paymentMode),
        xls.TextCellValue(p.notes),
      ]);
    }
    excel.delete('Sheet1');
    await _shareExcel(excel, 'payment_report.xlsx');
  }

  // ===========================================================
  // Labor list reports
  // ===========================================================

  Future<void> _generateLaborListPdf(BuildContext context, WidgetRef ref) async {
    final labors = await ref.read(laborRepositoryProvider).streamAll().first;

    final doc = pw.Document(theme: await _pdfTheme());
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (ctx) => _pdfHeader('All Labors List'),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Name', 'Mobile', 'Role', 'Daily Wage', 'Joining Date', 'Status'],
            data: labors
                .map((l) => [
                      l.name,
                      l.mobileNumber,
                      l.role,
                      Formatters.currency(l.dailyWage),
                      Formatters.date(l.joiningDate),
                      l.status,
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Total Labors: ${labors.length}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
        footer: _pdfFooter,
      ),
    );

    await _sharePdf(doc, 'all_labors_list.pdf');
  }

  Future<void> _generateLaborListExcel(BuildContext context, WidgetRef ref) async {
    final labors = await ref.read(laborRepositoryProvider).streamAll().first;

    final excel = xls.Excel.createExcel();
    final sheet = excel['Labors'];
    sheet.appendRow([
      xls.TextCellValue('Name'),
      xls.TextCellValue('Mobile'),
      xls.TextCellValue('Address'),
      xls.TextCellValue('Role'),
      xls.TextCellValue('Daily Wage'),
      xls.TextCellValue('Joining Date'),
      xls.TextCellValue('Status'),
      xls.TextCellValue('Advance Balance'),
    ]);
    for (final l in labors) {
      sheet.appendRow([
        xls.TextCellValue(l.name),
        xls.TextCellValue(l.mobileNumber),
        xls.TextCellValue(l.address),
        xls.TextCellValue(l.role),
        xls.DoubleCellValue(l.dailyWage),
        xls.TextCellValue(Formatters.date(l.joiningDate)),
        xls.TextCellValue(l.status),
        xls.DoubleCellValue(l.advanceDeduction0),
      ]);
    }
    excel.delete('Sheet1');
    await _shareExcel(excel, 'all_labors_list.xlsx');
  }

  // ===========================================================
  // Site list reports
  // ===========================================================

  Future<void> _generateSiteListPdf(BuildContext context, WidgetRef ref) async {
    final sites = await ref.read(siteRepositoryProvider).streamAll().first;

    final doc = pw.Document(theme: await _pdfTheme());
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (ctx) => _pdfHeader('All Sites List'),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Site', 'Code', 'Owner', 'Start Date', 'Status'],
            data: sites
                .map((s) => [
                      s.siteName,
                      s.siteCode,
                      s.ownerName,
                      Formatters.date(s.startDate),
                      s.status,
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Total Sites: ${sites.length}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
        footer: _pdfFooter,
      ),
    );

    await _sharePdf(doc, 'all_sites_list.pdf');
  }

  Future<void> _generateSiteListExcel(BuildContext context, WidgetRef ref) async {
    final sites = await ref.read(siteRepositoryProvider).streamAll().first;

    final excel = xls.Excel.createExcel();
    final sheet = excel['Sites'];
    sheet.appendRow([
      xls.TextCellValue('Site Name'),
      xls.TextCellValue('Site Code'),
      xls.TextCellValue('Owner'),
      xls.TextCellValue('Owner Contact'),
      xls.TextCellValue('Address'),
      xls.TextCellValue('Start Date'),
      xls.TextCellValue('Estimated Completion'),
      xls.TextCellValue('Actual Completion'),
      xls.TextCellValue('Status'),
    ]);
    for (final s in sites) {
      sheet.appendRow([
        xls.TextCellValue(s.siteName),
        xls.TextCellValue(s.siteCode),
        xls.TextCellValue(s.ownerName),
        xls.TextCellValue(s.ownerContactNumber),
        xls.TextCellValue(s.siteAddress),
        xls.TextCellValue(Formatters.date(s.startDate)),
        xls.TextCellValue(s.estimatedCompletionDate != null ? Formatters.date(s.estimatedCompletionDate!) : ''),
        xls.TextCellValue(s.actualCompletionDate != null ? Formatters.date(s.actualCompletionDate!) : ''),
        xls.TextCellValue(s.status),
      ]);
    }
    excel.delete('Sheet1');
    await _shareExcel(excel, 'all_sites_list.xlsx');
  }

  // ===========================================================
  // Labors assigned to a site
  // ===========================================================

  Future<void> _generateAssignedLaborsPdf(BuildContext context, WidgetRef ref) async {
    final site = await _pickSite(context, ref);
    if (site == null) return;
    final assignments = await ref.read(assignmentRepositoryProvider).streamBySite(site.id).first;
    final active = assignments.where((a) => a.status == 'active').toList();

    final doc = pw.Document(theme: await _pdfTheme());
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (ctx) => _pdfHeader('Labors Assigned — ${site.siteName} (${site.siteCode})'),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headers: ['Labor', 'Role', 'Assigned Date', 'Daily Wage'],
            data: active
                .map((a) => [
                      a.laborName,
                      a.role,
                      Formatters.date(a.assignedDate),
                      Formatters.currency(a.dailyWage),
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Total Active Labors: ${active.length}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
        footer: _pdfFooter,
      ),
    );

    await _sharePdf(doc, 'assigned_labors_${site.siteCode}.pdf');
  }

  Future<void> _generateAssignedLaborsExcel(BuildContext context, WidgetRef ref) async {
    final site = await _pickSite(context, ref);
    if (site == null) return;
    final assignments = await ref.read(assignmentRepositoryProvider).streamBySite(site.id).first;
    final active = assignments.where((a) => a.status == 'active').toList();

    final excel = xls.Excel.createExcel();
    final sheet = excel['Assigned Labors'];
    sheet.appendRow([
      xls.TextCellValue('Labor'),
      xls.TextCellValue('Role'),
      xls.TextCellValue('Assigned Date'),
      xls.TextCellValue('Daily Wage'),
      xls.TextCellValue('Status'),
    ]);
    for (final a in active) {
      sheet.appendRow([
        xls.TextCellValue(a.laborName),
        xls.TextCellValue(a.role),
        xls.TextCellValue(Formatters.date(a.assignedDate)),
        xls.DoubleCellValue(a.dailyWage),
        xls.TextCellValue(a.status),
      ]);
    }
    excel.delete('Sheet1');
    await _shareExcel(excel, 'assigned_labors_${site.siteCode}.xlsx');
  }

  // ===========================================================
  // Site-wise attendance — Daily / Weekly / Summary (Excel)
  // Weeks are simply consecutive 7-day blocks counted from whatever
  // "from date" the user picks — so a Thu-to-Wed work week buckets
  // correctly, same as a Mon-to-Sun one.
  // ===========================================================

  Future<void> _generateSiteAttendanceExcel(BuildContext context, WidgetRef ref) async {
    final site = await _pickSite(context, ref);
    if (site == null) return;
    if (!context.mounted) return;
    final range = await _pickDateRange(context);
    if (range == null) return;

    final records = await ref
        .read(attendanceRepositoryProvider)
        .getBySiteAndRange(site.id, range.start, range.end);

    // Full labor roster for the site (so labors with zero attendance
    // in this range still show up as a blank/absent row, not just
    // those who happen to have a record).
    final assignments = await ref.read(assignmentRepositoryProvider).streamBySite(site.id).first;
    final rosterIds = <String, String>{}; // laborId -> laborName
    for (final a in assignments) {
      rosterIds[a.laborId] = a.laborName;
    }
    for (final r in records) {
      rosterIds.putIfAbsent(r.laborId, () => r.laborName);
    }
    final laborIds = rosterIds.keys.toList()
      ..sort((a, b) => rosterIds[a]!.toLowerCase().compareTo(rosterIds[b]!.toLowerCase()));

    final startDateOnly = DateTime(range.start.year, range.start.month, range.start.day);
    final endDateOnly = DateTime(range.end.year, range.end.month, range.end.day);
    final totalDays = endDateOnly.difference(startDateOnly).inDays + 1;

    String dateLabel(int dayIndex) {
      final d = startDateOnly.add(Duration(days: dayIndex));
      return '${d.day.toString().padLeft(2, '0')} ${_monthName(d.month)}';
    }

    // recordsByLaborThenDayIndex[laborId][dayIndex from range start] = AttendanceModel
    final byLaborDay = <String, Map<int, AttendanceModel>>{};
    for (final r in records) {
      final dOnly = DateTime(r.date.year, r.date.month, r.date.day);
      final idx = dOnly.difference(startDateOnly).inDays;
      if (idx < 0 || idx >= totalDays) continue;
      byLaborDay.putIfAbsent(r.laborId, () => {});
      byLaborDay[r.laborId]![idx] = r;
    }

    final rangeLabel =
        '${startDateOnly.day}${_monthName(startDateOnly.month)}${startDateOnly.year}'
        '_to_${endDateOnly.day}${_monthName(endDateOnly.month)}${endDateOnly.year}';

    final excel = xls.Excel.createExcel();

    // --- Daily sheet: one column per date in the selected range ---
    final dailySheet = excel['Daily'];
    dailySheet.appendRow([
      xls.TextCellValue('Labor'),
      for (int d = 0; d < totalDays; d++) xls.TextCellValue(dateLabel(d)),
      xls.TextCellValue('Present Days'),
      xls.TextCellValue('Half Days'),
      xls.TextCellValue('Absent Days'),
    ]);
    for (final laborId in laborIds) {
      final dayMap = byLaborDay[laborId] ?? {};
      double present = 0, half = 0, absent = 0;
      final row = <xls.CellValue>[xls.TextCellValue(rosterIds[laborId]!)];
      for (int d = 0; d < totalDays; d++) {
        final rec = dayMap[d];
        if (rec == null) {
          row.add(xls.TextCellValue(''));
          continue;
        }
        final status = AttendanceStatusX.fromString(rec.status);
        switch (status) {
          case AttendanceStatus.present:
            present += 1;
            row.add(xls.TextCellValue('P'));
            break;
          case AttendanceStatus.halfDay:
            half += 1;
            row.add(xls.TextCellValue('H'));
            break;
          case AttendanceStatus.absent:
            absent += 1;
            row.add(xls.TextCellValue('A'));
            break;
        }
      }
      row.add(xls.DoubleCellValue(present + half * 0.5));
      row.add(xls.DoubleCellValue(half));
      row.add(xls.DoubleCellValue(absent));
      dailySheet.appendRow(row);
    }

    // --- Weekly sheet: present-day totals in consecutive 7-day blocks,
    // counted from the range's start date (whatever weekday that is) ---
    final weekBuckets = <(int, int)>[]; // (startDayIndex, endDayIndexInclusive)
    for (int d = 0; d < totalDays; d += 7) {
      final blockEnd = (d + 6) >= totalDays ? totalDays - 1 : d + 6;
      weekBuckets.add((d, blockEnd));
    }
    final weeklySheet = excel['Weekly'];
    weeklySheet.appendRow([
      xls.TextCellValue('Labor'),
      for (int i = 0; i < weekBuckets.length; i++)
        xls.TextCellValue(
            'Week ${i + 1} (${dateLabel(weekBuckets[i].$1)} - ${dateLabel(weekBuckets[i].$2)})'),
      xls.TextCellValue('Total Payable Days'),
    ]);
    for (final laborId in laborIds) {
      final dayMap = byLaborDay[laborId] ?? {};
      final row = <xls.CellValue>[xls.TextCellValue(rosterIds[laborId]!)];
      double periodTotal = 0;
      for (final bucket in weekBuckets) {
        double weekTotal = 0;
        for (int d = bucket.$1; d <= bucket.$2; d++) {
          final rec = dayMap[d];
          if (rec == null) continue;
          weekTotal += AttendanceStatusX.fromString(rec.status).wageFactor;
        }
        periodTotal += weekTotal;
        row.add(xls.DoubleCellValue(weekTotal));
      }
      row.add(xls.DoubleCellValue(periodTotal));
      weeklySheet.appendRow(row);
    }

    // --- Summary sheet: one totals row per labor for the whole range ---
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([
      xls.TextCellValue('Labor'),
      xls.TextCellValue('Present Days'),
      xls.TextCellValue('Half Days'),
      xls.TextCellValue('Absent Days'),
      xls.TextCellValue('Total Payable Days'),
    ]);
    for (final laborId in laborIds) {
      final dayMap = byLaborDay[laborId] ?? {};
      double present = 0, half = 0, absent = 0;
      for (final rec in dayMap.values) {
        switch (AttendanceStatusX.fromString(rec.status)) {
          case AttendanceStatus.present:
            present += 1;
            break;
          case AttendanceStatus.halfDay:
            half += 1;
            break;
          case AttendanceStatus.absent:
            absent += 1;
            break;
        }
      }
      summarySheet.appendRow([
        xls.TextCellValue(rosterIds[laborId]!),
        xls.DoubleCellValue(present),
        xls.DoubleCellValue(half),
        xls.DoubleCellValue(absent),
        xls.DoubleCellValue(present + half * 0.5),
      ]);
    }

    excel.delete('Sheet1');
    await _shareExcel(excel, 'attendance_${site.siteCode}_$rangeLabel.xlsx');
  }

  String _monthName(int month) {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return names[month - 1];
  }
}
