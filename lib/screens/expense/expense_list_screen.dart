import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../models/expense_model.dart';
import '../../models/supervisor_model.dart';
import '../../providers/expense_provider.dart';
import '../../providers/site_provider.dart';
import '../../providers/core_providers.dart';

class ExpenseListScreen extends ConsumerWidget {
  const ExpenseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(filteredExpensesProvider);
    final categoryFilter = ref.watch(expenseCategoryFilterProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Site Expenses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ['All', ...kExpenseCategories].map((cat) {
                final selected = categoryFilter == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => ref.read(expenseCategoryFilterProvider.notifier).state = cat,
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: expensesAsync.when(
              loading: () => const AppLoader(),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No expenses recorded',
                    subtitle: 'Log site expenses to track spending.',
                  );
                }
                final total = expenses.fold<double>(0, (s, e) => s + e.amount);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(color: AppColors.textSecondary)),
                          Text(Formatters.currency(total),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                        itemCount: expenses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final e = expenses[i];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.accent.withOpacity(0.15),
                                child: Text(e.category.isNotEmpty ? e.category[0] : '?',
                                    style: const TextStyle(color: AppColors.accent)),
                              ),
                              title: Text('${e.category} • ${e.siteName}'),
                              subtitle: Text('${e.description}\n${Formatters.date(e.date)} • Paid by ${e.paidBy}'),
                              isThreeLine: true,
                              trailing: Text(Formatters.currency(e.amount),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AddExpenseScreen extends ConsumerStatefulWidget {
  /// When set, this screen is being opened from SupervisorHomeScreen by
  /// a PIN-based supervisor: the site field is locked to their assigned
  /// site (they have no reason/permission to log expenses elsewhere),
  /// and the saved expense is stamped with their mobile number so the
  /// Firestore rule's isActiveSupervisorForSite() check passes.
  final SupervisorModel? supervisor;
  const AddExpenseScreen({super.key, this.supervisor});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _paidByController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedSiteId;
  String? _selectedSiteName;
  String _category = kExpenseCategories.first;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  bool get _isSupervisorMode => widget.supervisor != null;

  @override
  void initState() {
    super.initState();
    if (_isSupervisorMode) {
      _selectedSiteId = widget.supervisor!.assignedSiteId;
      _selectedSiteName = widget.supervisor!.assignedSiteName;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _paidByController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSiteId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a site')));
      return;
    }
    setState(() => _isSaving = true);
    try {
      const billUrl = '';
      final expense = ExpenseModel(
        id: '',
        date: _date,
        siteId: _selectedSiteId!,
        siteName: _selectedSiteName!,
        category: _category,
        description: _descriptionController.text.trim(),
        amount: double.parse(_amountController.text.trim()),
        paidBy: _paidByController.text.trim(),
        billImageUrl: billUrl,
        notes: _notesController.text.trim(),
        createdAt: DateTime.now(),
        addedByMobile: widget.supervisor?.mobileNumber,
      );
      await ref.read(expenseRepositoryProvider).add(expense);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sitesAsync = ref.watch(allSitesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isSupervisorMode)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_city_outlined),
                title: const Text('Site'),
                subtitle: Text(_selectedSiteName ?? ''),
                dense: true,
              )
            else
              sitesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Failed to load sites: $e'),
                data: (sites) => DropdownButtonFormField<String>(
                  initialValue: _selectedSiteId,
                  decoration: const InputDecoration(labelText: 'Site', prefixIcon: Icon(Icons.location_city_outlined, size: 20)),
                  items: sites
                      .map((s) => DropdownMenuItem(value: s.id, child: Text(s.siteName)))
                      .toList(),
                  onChanged: (v) {
                    final site = sites.firstWhere((s) => s.id == v);
                    setState(() {
                      _selectedSiteId = v;
                      _selectedSiteName = site.siteName;
                    });
                  },
                  validator: (v) => v == null ? 'Select a site' : null,
                ),
              ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined, size: 20)),
              items: kExpenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _descriptionController,
              label: 'Description',
              prefixIcon: Icons.description_outlined,
              validator: (v) => Validators.required(v, field: 'Description'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _amountController,
              label: 'Amount (₹)',
              prefixIcon: Icons.currency_rupee,
              keyboardType: TextInputType.number,
              validator: Validators.amount,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _paidByController,
              label: 'Paid By',
              prefixIcon: Icons.person_outline,
              validator: (v) => Validators.required(v, field: 'Paid by'),
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined, size: 20),
              title: const Text('Date'),
              subtitle: Text(Formatters.date(_date)),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2015),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 10),
            AppTextField(controller: _notesController, label: 'Notes (optional)', maxLines: 2),
            const SizedBox(height: 24),
            AppButton(label: 'Save Expense', onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}
