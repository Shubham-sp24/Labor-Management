import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../repositories/labor_repository.dart';
import '../repositories/site_repository.dart';
import '../repositories/assignment_repository.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/expense_repository.dart';
import '../repositories/advance_repository.dart';
import '../repositories/payment_repository.dart';
import '../repositories/supervisor_repository.dart';

// --- Services (singletons) ---
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());
final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

// --- Repositories (depend only on services, never on UI state) ---
final laborRepositoryProvider = Provider<LaborRepository>(
  (ref) => LaborRepository(ref.watch(firestoreServiceProvider)),
);

final siteRepositoryProvider = Provider<SiteRepository>(
  (ref) => SiteRepository(ref.watch(firestoreServiceProvider)),
);

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) => AssignmentRepository(ref.watch(firestoreServiceProvider)),
);

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(ref.watch(firestoreServiceProvider)),
);

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(ref.watch(firestoreServiceProvider)),
);

final advanceRepositoryProvider = Provider<AdvanceRepository>(
  (ref) => AdvanceRepository(ref.watch(firestoreServiceProvider)),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(firestoreServiceProvider)),
);

final supervisorRepositoryProvider = Provider<SupervisorRepository>(
  (ref) => SupervisorRepository(ref.watch(firestoreServiceProvider)),
);
