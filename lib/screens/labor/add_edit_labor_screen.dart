import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/labor_model.dart';
import '../../providers/core_providers.dart';

class AddEditLaborScreen extends ConsumerStatefulWidget {
  final LaborModel? existingLabor;
  const AddEditLaborScreen({super.key, this.existingLabor});

  @override
  ConsumerState<AddEditLaborScreen> createState() => _AddEditLaborScreenState();
}

class _AddEditLaborScreenState extends ConsumerState<AddEditLaborScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _addressController;
  late final TextEditingController _wageController;
  late final TextEditingController _advanceBalanceController;
  late final TextEditingController _customRoleController;

  String _selectedRole = kDefaultLaborRoles.first;
  DateTime _joiningDate = DateTime.now();
  String _status = 'active';
  bool _isSaving = false;

  bool get _isEditing => widget.existingLabor != null;

  @override
  void initState() {
    super.initState();
    final l = widget.existingLabor;
    _nameController = TextEditingController(text: l?.name ?? '');
    _mobileController = TextEditingController(text: l?.mobileNumber ?? '');
    _addressController = TextEditingController(text: l?.address ?? '');
    _wageController = TextEditingController(text: l != null ? l.dailyWage.toStringAsFixed(0) : '');
    _advanceBalanceController =
        TextEditingController(text: l != null ? l.advanceDeduction0.toStringAsFixed(0) : '0');
    _customRoleController = TextEditingController();
    if (l != null) {
      _joiningDate = l.joiningDate;
      _status = l.status;
      _selectedRole = kDefaultLaborRoles.contains(l.role) ? l.role : 'Other';
      if (_selectedRole == 'Other') _customRoleController.text = l.role;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _wageController.dispose();
    _advanceBalanceController.dispose();
    _customRoleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final photoUrl = widget.existingLabor?.photoUrl ?? '';

      final role = _selectedRole == 'Other' ? _customRoleController.text.trim() : _selectedRole;
      final repo = ref.read(laborRepositoryProvider);

      if (_isEditing) {
        final updated = widget.existingLabor!.copyWith(
          name: _nameController.text.trim(),
          mobileNumber: _mobileController.text.trim(),
          address: _addressController.text.trim(),
          photoUrl: photoUrl,
          role: role,
          dailyWage: double.parse(_wageController.text.trim()),
          joiningDate: _joiningDate,
          status: _status,
          advanceDeduction0: double.parse(_advanceBalanceController.text.trim()),
        );
        await repo.update(updated);
      } else {
        final now = DateTime.now();
        final newLabor = LaborModel(
          id: '', // Firestore assigns the id on add()
          name: _nameController.text.trim(),
          mobileNumber: _mobileController.text.trim(),
          address: _addressController.text.trim(),
          photoUrl: photoUrl,
          role: role,
          dailyWage: double.parse(_wageController.text.trim()),
          joiningDate: _joiningDate,
          status: _status,
          advanceDeduction0: double.parse(_advanceBalanceController.text.trim()),
          createdAt: now,
          updatedAt: now,
        );
        await repo.add(newLabor);
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      // TEMPORARY DEBUG: prints the exact UID and role Firestore sees
      // right now, so we can pinpoint why the write is being denied.
      // ignore: avoid_print
      print('--- DEBUG permission-denied investigation ---');
      final currentUser = FirebaseAuth.instance.currentUser;
      // ignore: avoid_print
      print('Current signed-in UID: ${currentUser?.uid}');
      // ignore: avoid_print
      print('Current signed-in email: ${currentUser?.email}');
      if (currentUser != null) {
        try {
          final doc = await FirebaseFirestore.instance.collection('Users').doc(currentUser.uid).get();
          // ignore: avoid_print
          print('Users/${currentUser.uid} exists: ${doc.exists}');
          // ignore: avoid_print
          print('Users/${currentUser.uid} data: ${doc.data()}');
        } catch (debugError) {
          // ignore: avoid_print
          print('Could not read own Users doc for debug: $debugError');
        }
      }
      // ignore: avoid_print
      print('--- end debug ---');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Labor'),
        content: Text('Remove ${widget.existingLabor!.name} permanently? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(laborRepositoryProvider).delete(widget.existingLabor!.id);
      if (mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Labor' : 'Add Labor'),
        actions: [
          if (_isEditing)
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _confirmDelete),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: CircleAvatar(
                radius: 46,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: Icon(Icons.person_outline, size: 40, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _nameController,
              label: 'Full Name',
              prefixIcon: Icons.person_outline,
              validator: (v) => Validators.required(v, field: 'Name'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _mobileController,
              label: 'Mobile Number',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: Validators.mobile,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _addressController,
              label: 'Address',
              prefixIcon: Icons.home_outlined,
              maxLines: 2,
              validator: (v) => Validators.required(v, field: 'Address'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(labelText: 'Role', prefixIcon: Icon(Icons.badge_outlined, size: 20)),
              items: kDefaultLaborRoles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) => setState(() => _selectedRole = v!),
            ),
            if (_selectedRole == 'Other') ...[
              const SizedBox(height: 14),
              AppTextField(
                controller: _customRoleController,
                label: 'Custom Role Name',
                validator: (v) => Validators.required(v, field: 'Role name'),
              ),
            ],
            const SizedBox(height: 14),
            AppTextField(
              controller: _wageController,
              label: 'Daily Wage (₹)',
              prefixIcon: Icons.currency_rupee,
              keyboardType: TextInputType.number,
              validator: Validators.amount,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _advanceBalanceController,
              label: 'Advance Balance (₹)',
              hint: 'Outstanding advance this labor currently owes',
              prefixIcon: Icons.account_balance_wallet_outlined,
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Enter 0 if none';
                final parsed = double.tryParse(v.trim());
                if (parsed == null) return 'Enter a valid number';
                if (parsed < 0) return 'Cannot be negative';
                return null;
              },
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined, size: 20),
              title: const Text('Joining Date'),
              subtitle: Text('${_joiningDate.day}/${_joiningDate.month}/${_joiningDate.year}'),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _joiningDate,
                  firstDate: DateTime(2015),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _joiningDate = picked);
              },
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              subtitle: Text(_status == 'active' ? 'Labor is currently active' : 'Labor is inactive'),
              value: _status == 'active',
              onChanged: (v) => setState(() => _status = v ? 'active' : 'inactive'),
            ),
            const SizedBox(height: 24),
            AppButton(label: _isEditing ? 'Update Labor' : 'Save Labor', onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}
