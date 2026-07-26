import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/site_model.dart';
import '../../providers/core_providers.dart';

class AddEditSiteScreen extends ConsumerStatefulWidget {
  final SiteModel? existingSite;
  const AddEditSiteScreen({super.key, this.existingSite});

  @override
  ConsumerState<AddEditSiteScreen> createState() => _AddEditSiteScreenState();
}

class _AddEditSiteScreenState extends ConsumerState<AddEditSiteScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _ownerController;
  late final TextEditingController _ownerContactController;
  late final TextEditingController _addressController;

  DateTime _startDate = DateTime.now();
  DateTime? _estimatedCompletion;
  String _status = 'active';
  bool _isSaving = false;

  bool get _isEditing => widget.existingSite != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existingSite;
    _nameController = TextEditingController(text: s?.siteName ?? '');
    _codeController = TextEditingController(text: s?.siteCode ?? '');
    _ownerController = TextEditingController(text: s?.ownerName ?? '');
    _ownerContactController = TextEditingController(text: s?.ownerContactNumber ?? '');
    _addressController = TextEditingController(text: s?.siteAddress ?? '');
    if (s != null) {
      _startDate = s.startDate;
      _estimatedCompletion = s.estimatedCompletionDate;
      _status = s.status;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _ownerController.dispose();
    _ownerContactController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(siteRepositoryProvider);
      if (_isEditing) {
        final updated = widget.existingSite!.copyWith(
          siteName: _nameController.text.trim(),
          siteCode: _codeController.text.trim(),
          ownerName: _ownerController.text.trim(),
          ownerContactNumber: _ownerContactController.text.trim(),
          siteAddress: _addressController.text.trim(),
          startDate: _startDate,
          estimatedCompletionDate: _estimatedCompletion,
          status: _status,
        );
        await repo.update(updated);
      } else {
        final now = DateTime.now();
        final site = SiteModel(
          id: '',
          siteName: _nameController.text.trim(),
          siteCode: _codeController.text.trim(),
          ownerName: _ownerController.text.trim(),
          ownerContactNumber: _ownerContactController.text.trim(),
          siteAddress: _addressController.text.trim(),
          startDate: _startDate,
          estimatedCompletionDate: _estimatedCompletion,
          status: _status,
          createdAt: now,
          updatedAt: now,
        );
        await repo.add(site);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<DateTime?> _pickDate(DateTime initial) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Site' : 'Add Site')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppTextField(
              controller: _nameController,
              label: 'Site Name',
              prefixIcon: Icons.location_city_outlined,
              validator: (v) => Validators.required(v, field: 'Site name'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _codeController,
              label: 'Site Code',
              prefixIcon: Icons.qr_code,
              validator: (v) => Validators.required(v, field: 'Site code'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _ownerController,
              label: 'Owner Name',
              prefixIcon: Icons.person_outline,
              validator: (v) => Validators.required(v, field: 'Owner name'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _ownerContactController,
              label: 'Owner Contact Number',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: Validators.mobile,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _addressController,
              label: 'Site Address',
              prefixIcon: Icons.map_outlined,
              maxLines: 2,
              validator: (v) => Validators.required(v, field: 'Site address'),
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined, size: 20),
              title: const Text('Start Date'),
              subtitle: Text('${_startDate.day}/${_startDate.month}/${_startDate.year}'),
              onTap: () async {
                final picked = await _pickDate(_startDate);
                if (picked != null) setState(() => _startDate = picked);
              },
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available_outlined, size: 20),
              title: const Text('Estimated Completion Date'),
              subtitle: Text(_estimatedCompletion == null
                  ? 'Not set'
                  : '${_estimatedCompletion!.day}/${_estimatedCompletion!.month}/${_estimatedCompletion!.year}'),
              onTap: () async {
                final picked = await _pickDate(_estimatedCompletion ?? _startDate);
                if (picked != null) setState(() => _estimatedCompletion = picked);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.flag_outlined, size: 20)),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'onHold', child: Text('On Hold')),
                DropdownMenuItem(value: 'completed', child: Text('Completed')),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 24),
            AppButton(label: _isEditing ? 'Update Site' : 'Save Site', onPressed: _save, isLoading: _isSaving),
          ],
        ),
      ),
    );
  }
}
