import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/expense_model.dart';
import 'core_providers.dart';

final allExpensesProvider = StreamProvider<List<ExpenseModel>>((ref) {
  return ref.watch(expenseRepositoryProvider).streamAll();
});

final expensesBySiteProvider = StreamProvider.family<List<ExpenseModel>, String>((ref, siteId) {
  return ref.watch(expenseRepositoryProvider).streamBySite(siteId);
});

final expenseCategoryFilterProvider = StateProvider<String>((ref) => 'All');

final filteredExpensesProvider = Provider<AsyncValue<List<ExpenseModel>>>((ref) {
  final asyncExpenses = ref.watch(allExpensesProvider);
  final category = ref.watch(expenseCategoryFilterProvider);
  return asyncExpenses.whenData((expenses) {
    if (category == 'All') return expenses;
    return expenses.where((e) => e.category == category).toList();
  });
});
