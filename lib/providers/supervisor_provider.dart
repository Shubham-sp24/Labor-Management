import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/supervisor_model.dart';
import 'core_providers.dart';

final allSupervisorsProvider = StreamProvider<List<SupervisorModel>>((ref) {
  return ref.watch(supervisorRepositoryProvider).streamAll();
});
