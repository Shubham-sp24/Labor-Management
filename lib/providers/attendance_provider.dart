import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/attendance_model.dart';
import 'core_providers.dart';

/// Date currently shown on the Attendance screen (defaults to today).
final attendanceSelectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

/// Site filter for the Attendance screen ('All' shows every site's records).
final attendanceSiteFilterProvider = StateProvider<String?>((ref) => null);

final attendanceForDateProvider =
    StreamProvider.family<List<AttendanceModel>, DateTime>((ref, date) {
  return ref.watch(attendanceRepositoryProvider).streamByDate(date);
});

final attendanceForSiteRangeProvider = StreamProvider.family<List<AttendanceModel>,
    ({String siteId, DateTime start, DateTime end})>((ref, args) {
  return ref
      .watch(attendanceRepositoryProvider)
      .streamBySiteAndRange(args.siteId, args.start, args.end);
});

/// Same as [attendanceForDateProvider] but scoped to one site — used by
/// SupervisorHomeScreen. Firestore rules can't enforce this scoping for
/// a PIN-supervisor (no request.auth to check against), so this exists
/// to at least keep the query itself narrow rather than pulling every
/// site's attendance client-side.
final attendanceForSiteDateProvider =
    StreamProvider.family<List<AttendanceModel>, ({String siteId, DateTime date})>((ref, args) {
  final start = DateTime(args.date.year, args.date.month, args.date.day);
  final end = start.add(const Duration(days: 1));
  return ref
      .watch(attendanceRepositoryProvider)
      .streamBySiteAndRange(args.siteId, start, end);
});
