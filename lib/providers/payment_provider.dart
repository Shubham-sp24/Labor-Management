import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/payment_model.dart';
import 'core_providers.dart';

final allPaymentsProvider = StreamProvider<List<PaymentModel>>((ref) {
  return ref.watch(paymentRepositoryProvider).streamAll();
});

final paymentsByLaborProvider = StreamProvider.family<List<PaymentModel>, String>((ref, laborId) {
  return ref.watch(paymentRepositoryProvider).streamByLabor(laborId);
});
