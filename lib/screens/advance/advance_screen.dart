import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/advance_model.dart';
import '../../providers/advance_provider.dart';
import '../../providers/labor_provider.dart';
import '../../providers/site_provider.dart';
import '../../providers/core_providers.dart';

class AdvanceScreen extends ConsumerStatefulWidget {
  const AdvanceScreen({super.key});

  @override
  ConsumerState<AdvanceScreen> createState() => _AdvanceScreenState();
}

class _AdvanceScreenState extends ConsumerState<AdvanceScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advances'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: 'Labor Advances'), Tab(text: 'Site Advances')],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            _showAddLaborAdvanceSheet(context);
          } else {
            _showAddSiteAdvanceSheet(context);
          }
        },
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_LaborAdvanceTab(), _SiteAdvanceTab()],
      ),
    );
  }

  void _showAddLaborAdvanceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddLaborAdvanceSheet(),
    );
  }

  void _showAddSiteAdvanceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddSiteAdvanceSheet(),
    );
  }
}

class _LaborAdvanceTab extends ConsumerWidget {
  const _LaborAdvanceTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advancesAsync = ref.watch(allLaborAdvancesProvider);
    return advancesAsync.when(
      loading: () => const AppLoader(),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (advances) {
        if (advances.isEmpty) {
          return const EmptyStateView(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No labor advances',
            subtitle: 'Record advances given to labors here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
          itemCount: advances.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final a = advances[i];
            return Card(
              child: ListTile(
                title: Text('${a.laborName} • ${Formatters.currency(a.amount)}'),
                subtitle: Text('${a.reason} • ${Formatters.date(a.date)}'),
                trailing: StatusChip(
                  label: a.settled ? 'Settled' : 'Pending',
                  color: a.settled ? AppColors.success : AppColors.warning,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SiteAdvanceTab extends ConsumerWidget {
  const _SiteAdvanceTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sitesAsync = ref.watch(allSitesProvider);
    return sitesAsync.when(
      loading: () => const AppLoader(),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (sites) {
        if (sites.isEmpty) {
          return const EmptyStateView(
            icon: Icons.location_city_outlined,
            title: 'No sites yet',
            subtitle: 'Add a site first to record site advances.',
          );
        }
        // Aggregate across every site's advances stream.
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
          itemCount: sites.length,
          itemBuilder: (context, i) {
            final site = sites[i];
            return Consumer(builder: (context, ref, _) {
              final advancesAsync = ref.watch(siteAdvancesProvider(site.id));
              return advancesAsync.maybeWhen(
                data: (advances) {
                  if (advances.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ExpansionTile(
                        title: Text(site.siteName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${advances.length} advance(s)'),
                        children: advances
                            .map((a) => ListTile(
                                  title: Text(Formatters.currency(a.amount)),
                                  subtitle: Text('${a.sitePersonName} • ${Formatters.date(a.date)}'),
                                ))
                            .toList(),
                      ),
                    ),
                  );
                },
                orElse: () => const SizedBox.shrink(),
              );
            });
          },
        );
      },
    );
  }
}

class _AddLaborAdvanceSheet extends ConsumerStatefulWidget {
  const _AddLaborAdvanceSheet();
  @override
  ConsumerState<_AddLaborAdvanceSheet> createState() => _AddLaborAdvanceSheetState();
}

class _AddLaborAdvanceSheetState extends ConsumerState<_AddLaborAdvanceSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _laborId;
  String? _laborName;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _laborId == null) return;
    setState(() => _isSaving = true);
    final advance = LaborAdvanceModel(
      id: '',
      laborId: _laborId!,
      laborName: _laborName!,
      date: _date,
      amount: double.parse(_amountController.text.trim()),
      reason: _reasonController.text.trim(),
      createdAt: DateTime.now(),
    );
    await ref.read(advanceRepositoryProvider).addLaborAdvance(advance);
    // Keep the labor's running advance balance (advanceDeduction0) in
    // sync so the Payment screen prefills the right deduction amount.
    await ref.read(laborRepositoryProvider).adjustAdvanceBalance(_laborId!, advance.amount);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final laborsAsync = ref.watch(activeLaborsProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Labor Advance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            laborsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (labors) => DropdownButtonFormField<String>(
                initialValue: _laborId,
                decoration: const InputDecoration(labelText: 'Labor'),
                items: labors.map((l) => DropdownMenuItem(value: l.id, child: Text(l.name))).toList(),
                onChanged: (v) {
                  final labor = labors.firstWhere((l) => l.id == v);
                  setState(() {
                    _laborId = v;
                    _laborName = labor.name;
                  });
                },
                validator: (v) => v == null ? 'Select labor' : null,
              ),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _amountController,
              label: 'Amount (₹)',
              keyboardType: TextInputType.number,
              validator: Validators.amount,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _reasonController,
              label: 'Reason',
              validator: (v) => Validators.required(v, field: 'Reason'),
            ),
            const SizedBox(height: 20),
            AppButton(label: 'Save', onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}

class _AddSiteAdvanceSheet extends ConsumerStatefulWidget {
  const _AddSiteAdvanceSheet();
  @override
  ConsumerState<_AddSiteAdvanceSheet> createState() => _AddSiteAdvanceSheetState();
}

class _AddSiteAdvanceSheetState extends ConsumerState<_AddSiteAdvanceSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _personController = TextEditingController();
  String? _siteId;
  String? _siteName;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _siteId == null) return;
    setState(() => _isSaving = true);
    final advance = SiteAdvanceModel(
      id: '',
      siteId: _siteId!,
      siteName: _siteName!,
      sitePersonName: _personController.text.trim(),
      date: _date,
      amount: double.parse(_amountController.text.trim()),
      createdAt: DateTime.now(),
    );
    await ref.read(advanceRepositoryProvider).addSiteAdvance(advance);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sitesAsync = ref.watch(allSitesProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Site Advance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            sitesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (sites) => DropdownButtonFormField<String>(
                initialValue: _siteId,
                decoration: const InputDecoration(labelText: 'Site'),
                items: sites.map((s) => DropdownMenuItem(value: s.id, child: Text(s.siteName))).toList(),
                onChanged: (v) {
                  final site = sites.firstWhere((s) => s.id == v);
                  setState(() {
                    _siteId = v;
                    _siteName = site.siteName;
                  });
                },
                validator: (v) => v == null ? 'Select site' : null,
              ),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _personController,
              label: 'Site Person Name',
              validator: (v) => Validators.required(v, field: 'Site person name'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _amountController,
              label: 'Amount (₹)',
              keyboardType: TextInputType.number,
              validator: Validators.amount,
            ),
            const SizedBox(height: 20),
            AppButton(label: 'Save', onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}
