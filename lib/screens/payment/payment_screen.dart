import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/attendance_model.dart';
import '../../models/payment_model.dart';
import '../../providers/payment_provider.dart';
import '../../providers/labor_provider.dart';
import '../../providers/core_providers.dart';

class PaymentScreen extends ConsumerWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(allPaymentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Labor Payments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => const _RunPaymentSheet(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New Payment'),
      ),
      body: paymentsAsync.when(
        loading: () => const AppLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (payments) {
          if (payments.isEmpty) {
            return const EmptyStateView(
              icon: Icons.payments_outlined,
              title: 'No payments recorded',
              subtitle: 'Run a payment to pay out labor wages for a period.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: payments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final p = payments[i];
              final hasPending = p.pendingAmount > 0;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0x1A2E9E5B),
                    child: Icon(
                      hasPending ? Icons.hourglass_bottom : Icons.payments_outlined,
                      color: hasPending ? AppColors.warning : AppColors.success,
                    ),
                  ),
                  title: Text('${p.laborName} • ${Formatters.currency(p.paidAmount)}'),
                  subtitle: Text(
                      '${p.attendanceDays} days × ${Formatters.currency(p.dailyWage)}\n'
                      'Advance deducted: ${Formatters.currency(p.advanceDeduction)} • ${p.paymentMode}'
                      '${hasPending ? '\nPending: ${Formatters.currency(p.pendingAmount)}' : ''}'),
                  isThreeLine: true,
                  trailing: Text(Formatters.date(p.paidDate), style: const TextStyle(fontSize: 11)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Bottom sheet that runs a payment for a labor over a date range.
///
/// - Gross pay is prefilled from attendance: sum(attendance-day-factor)
///   x daily wage.
/// - Advance deduction is prefilled from the labor's running advance
///   balance (`advanceDeduction0`, editable on the Add/Edit Labor
///   screen) rather than typed in fresh each time — but stays editable
///   here in case only part of it should be recovered this run.
/// - Any unpaid balance left over from a previous payment run for this
///   labor is pulled in automatically as "Previous Balance Due".
/// - "Amount Paying Now" defaults to the full net payable but can be
///   reduced for a partial payment; whatever's left over is saved as
///   this run's Pending amount and shown again next time.
/// - "Amount Paying Now" can never exceed Net Payable — that's the
///   most this run can legitimately pay out for the work done. This
///   guard applies only to payments; it has no effect on Labor
///   Advances, which remain a separate, unrestricted flow.
/// - Gross pay is calculated from *unpaid* attendance only
///   (`AttendanceModel.paymentStatus == 'unpaid'`), not from every
///   attendance record in the date range. Once a day is settled by a
///   payment run it's marked 'paid' and can never be selected again,
///   which is what stops the same labor being paid twice for the same
///   days.
/// - Confirm & Pay is disabled only when there's truly nothing owed —
///   i.e. no unpaid attendance AND no previous balance due. A labor
///   with zero new unpaid attendance but a real previous balance
///   (e.g. they were partially paid last run) can still be paid that
///   balance; it's a valid payment with no attendance attached.
class _RunPaymentSheet extends ConsumerStatefulWidget {
  const _RunPaymentSheet();

  @override
  ConsumerState<_RunPaymentSheet> createState() => _RunPaymentSheetState();
}

class _RunPaymentSheetState extends ConsumerState<_RunPaymentSheet> {
  String? _laborId;
  DateTime _periodStart = DateTime.now().subtract(const Duration(days: 7));
  DateTime _periodEnd = DateTime.now();
  String _paymentMode = kPaymentModes.first;
  bool _isCalculating = false;
  bool _isSaving = false;

  double _attendanceDays = 0;
  double _dailyWage = 0;
  double _previousBalanceDue = 0;
  List<String> _advanceIdsToSettle = [];
  double _unsettledAdvanceTotal = 0;

  /// The actual unpaid attendance records for this labor/date range —
  /// this, not the date range by itself, is what gets settled by this
  /// payment run. Populated by [_calculate].
  List<AttendanceModel> _unpaidAttendance = [];

  final _advanceDeductionController = TextEditingController(text: '0');
  final _paidAmountController = TextEditingController(text: '0');
  bool _paidAmountManuallyEdited = false;

  @override
  void dispose() {
    _advanceDeductionController.dispose();
    _paidAmountController.dispose();
    super.dispose();
  }

  double get _gross => _attendanceDays * _dailyWage;
  double get _payable => _gross + _previousBalanceDue;
  double get _advanceDeduction => double.tryParse(_advanceDeductionController.text.trim()) ?? 0;
  double get _netAmount => _payable - _advanceDeduction;
  double get _paidAmount => double.tryParse(_paidAmountController.text.trim()) ?? 0;
  double get _pendingAmount => (_netAmount - _paidAmount).clamp(0, double.infinity);

  /// True once the entered "Amount Paying Now" is more than what's
  /// actually owed for this run. A small epsilon absorbs floating
  /// point rounding so e.g. 999.9999999 vs 1000 doesn't false-trigger.
  bool get _exceedsNetPayable => _paidAmount > _netAmount + 0.005;

  /// True once attendance has been calculated for a labor and there's
  /// nothing unpaid left to settle in the chosen date range — either
  /// because none was marked, or a previous payment run already
  /// settled all of it. Blocks a repeat/duplicate payment.
  ///
  /// NOTE: this used to also block whenever `_unpaidAttendance` was
  /// empty, regardless of `_previousBalanceDue`. That meant a labor
  /// with a leftover balance from a partial payment (e.g. paid ₹300
  /// of a ₹500 net, leaving ₹200 due) could never be paid that ₹200
  /// once their attendance was fully settled — the button stayed
  /// disabled even though Net Payable was clearly > 0. A payment run
  /// with zero new attendance but a real previous balance is valid
  /// (it's a pure balance settlement), so this now only blocks when
  /// there's truly nothing owed at all.
  bool get _nothingToSettle =>
      !_isCalculating && _laborId != null && _gross <= 0 && _previousBalanceDue <= 0;

  Future<void> _calculate() async {
    if (_laborId == null) return;
    setState(() {
      _isCalculating = true;
      _paidAmountManuallyEdited = false;
    });

    final labor = await ref.read(laborRepositoryProvider).getById(_laborId!);
    // Only attendance that hasn't already been settled by a payment is
    // eligible here — this is what stops the same days being paid for
    // twice if "Run Payment" is opened again for the same range.
    final unpaidAttendance = await ref
        .read(attendanceRepositoryProvider)
        .getUnpaidByLaborAndRange(_laborId!, _periodStart, _periodEnd);
    final unsettled = await ref.read(advanceRepositoryProvider).getUnsettledForLabor(_laborId!);
    final lastPayment = await ref.read(paymentRepositoryProvider).getLatestByLabor(_laborId!);

    double days = 0;
    for (final a in unpaidAttendance) {
      if (a.status == 'present') days += 1;
      if (a.status == 'halfDay') days += 0.5;
    }

    setState(() {
      _dailyWage = labor?.dailyWage ?? 0;
      _attendanceDays = days;
      _unpaidAttendance = unpaidAttendance;
      _previousBalanceDue = lastPayment?.pendingAmount ?? 0;
      _unsettledAdvanceTotal = unsettled.fold<double>(0, (s, a) => s + a.amount);
      _advanceIdsToSettle = unsettled.map((a) => a.id).toList();
      _advanceDeductionController.text = (labor?.advanceDeduction0 ?? 0).toStringAsFixed(0);
      _isCalculating = false;
    });
    _syncPaidAmountToNet();
  }

  /// Keeps "Amount Paying Now" following the calculated net amount
  /// until the user deliberately types their own figure in — after
  /// that we leave their entry alone.
  void _syncPaidAmountToNet() {
    if (_paidAmountManuallyEdited) return;
    _paidAmountController.text = _netAmount.clamp(0, double.infinity).toStringAsFixed(0);
  }

  Future<void> _savePayment() async {
    if (_laborId == null) return;
    // Belt-and-braces: the Confirm & Pay button is already disabled
    // while either of these is true, but guard the save itself too in
    // case this method is ever called from somewhere else in future.
    if (_exceedsNetPayable) return;
    if (_nothingToSettle) return;

    setState(() => _isSaving = true);
    try {
      final labor = await ref.read(laborRepositoryProvider).getById(_laborId!);
      final gross = _gross;
      final advanceDeduction = _advanceDeduction;
      final net = _netAmount;
      final paid = _paidAmount;
      final pending = _pendingAmount;

      final payment = PaymentModel(
        id: '',
        laborId: _laborId!,
        laborName: labor?.name ?? '',
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        attendanceDays: _attendanceDays,
        dailyWage: _dailyWage,
        grossAmount: gross,
        advanceDeduction: advanceDeduction,
        netAmount: net,
        previousBalanceDue: _previousBalanceDue,
        paidAmount: paid,
        pendingAmount: pending,
        paidDate: DateTime.now(),
        paymentMode: _paymentMode,
        createdAt: DateTime.now(),
        attendanceIds: _unpaidAttendance.map((a) => a.id).toList(),
      );

      // Writes the payment doc and marks every settled attendance
      // record 'paid' in one atomic batch, so this run's attendance
      // can never be picked up by a later payment run.
      await ref.read(paymentRepositoryProvider).addWithAttendanceSettlement(
            payment: payment,
            attendanceToSettle: _unpaidAttendance,
            attendanceRepo: ref.read(attendanceRepositoryProvider),
          );

      // Recover this run's deduction from the labor's running advance
      // balance. Only mark the individual advance-history entries as
      // settled once the deduction covers everything outstanding —
      // otherwise leave them pending so partial recovery is still
      // reflected in the Advance History list.
      if (advanceDeduction > 0) {
        await ref.read(laborRepositoryProvider).adjustAdvanceBalance(_laborId!, -advanceDeduction);
      }
      if (advanceDeduction >= _unsettledAdvanceTotal && _unsettledAdvanceTotal > 0) {
        final advanceRepo = ref.read(advanceRepositoryProvider);
        for (final id in _advanceIdsToSettle) {
          await advanceRepo.markLaborAdvanceSettled(id);
        }
      }

      if (mounted) Navigator.pop(context);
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
    final laborsAsync = ref.watch(activeLaborsProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Run Payment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            laborsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (labors) => DropdownButtonFormField<String>(
                initialValue: _laborId,
                decoration: const InputDecoration(labelText: 'Labor'),
                items: labors.map((l) => DropdownMenuItem(value: l.id, child: Text(l.name))).toList(),
                onChanged: (v) {
                  setState(() => _laborId = v);
                  _calculate();
                },
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('From', style: TextStyle(fontSize: 12)),
                    subtitle: Text(Formatters.date(_periodStart)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context, initialDate: _periodStart, firstDate: DateTime(2015), lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _periodStart = picked);
                        _calculate();
                      }
                    },
                  ),
                ),
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('To', style: TextStyle(fontSize: 12)),
                    subtitle: Text(Formatters.date(_periodEnd)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context, initialDate: _periodEnd, firstDate: DateTime(2015), lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _periodEnd = picked);
                        _calculate();
                      }
                    },
                  ),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: _paymentMode,
              decoration: const InputDecoration(labelText: 'Payment Mode'),
              items: kPaymentModes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setState(() => _paymentMode = v!),
            ),
            const SizedBox(height: 16),
            if (_isCalculating) const AppLoader(),
            if (_nothingToSettle)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  'Nothing to pay — no unpaid attendance and no previous balance due.',
                  style: const TextStyle(fontSize: 13, color: AppColors.error, fontWeight: FontWeight.w500),
                ),
              ),
            if (!_isCalculating && _laborId != null) ...[
              Card(
                color: AppColors.background,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _SummaryRow('Attendance Days', '$_attendanceDays'),
                      _SummaryRow('Daily Wage', Formatters.currency(_dailyWage)),
                      _SummaryRow('Gross Amount', Formatters.currency(_gross)),
                      if (_previousBalanceDue > 0)
                        _SummaryRow('Previous Balance Due', '+ ${Formatters.currency(_previousBalanceDue)}'),
                      const Divider(),
                      AppTextField(
                        controller: _advanceDeductionController,
                        label: 'Advance Deduction (₹)',
                        hint: 'Prefilled from labor\u2019s advance balance',
                        prefixIcon: Icons.remove_circle_outline,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          setState(() {});
                          if (!_paidAmountManuallyEdited) _syncPaidAmountToNet();
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Editable — defaults to the labor\u2019s current advance balance.',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                      const Divider(),
                      _SummaryRow('Net Payable', Formatters.currency(_netAmount), bold: true),
                      const SizedBox(height: 10),
                      AppTextField(
                        controller: _paidAmountController,
                        label: 'Amount Paying Now (₹)',
                        hint: 'Defaults to Net Payable — reduce for a partial payment',
                        prefixIcon: Icons.currency_rupee,
                        keyboardType: TextInputType.number,
                        onChanged: (_) {
                          setState(() => _paidAmountManuallyEdited = true);
                        },
                      ),
                      if (_exceedsNetPayable)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Amount paying now can\u2019t exceed Net Payable '
                              '(${Formatters.currency(_netAmount)}).',
                              style: const TextStyle(fontSize: 12, color: AppColors.error),
                            ),
                          ),
                        ),
                      const Divider(),
                      _SummaryRow('Pending After This Payment', Formatters.currency(_pendingAmount),
                          bold: _pendingAmount > 0),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            AppButton(
              label: 'Confirm & Pay',
              onPressed: (_laborId != null &&
                      !_isCalculating &&
                      !_exceedsNetPayable &&
                      !_nothingToSettle)
                  ? _savePayment
                  : null,
              isLoading: _isSaving,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w500)),
        ],
      ),
    );
  }
}