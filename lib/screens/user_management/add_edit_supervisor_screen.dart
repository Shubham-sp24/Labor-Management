import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/app_snackbar.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/supervisor_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/site_provider.dart';
import '../../repositories/supervisor_repository.dart';

class AddEditSupervisorScreen extends ConsumerStatefulWidget {
  final SupervisorModel? existingSupervisor;
  const AddEditSupervisorScreen({super.key, this.existingSupervisor});

  @override
  ConsumerState<AddEditSupervisorScreen> createState() => _AddEditSupervisorScreenState();
}

class _AddEditSupervisorScreenState extends ConsumerState<AddEditSupervisorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _pinController;

  String? _selectedSiteId;
  String? _selectedSiteName;
  bool _isSaving = false;
  bool _obscurePin = true;

  bool get _isEditing => widget.existingSupervisor != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existingSupervisor;
    _nameController = TextEditingController(text: s?.name ?? '');
    _mobileController = TextEditingController(text: s?.mobileNumber ?? '');
    // PIN is never fetched back from Firestore (only the hash is
    // stored) — editing always starts blank; leaving it blank on save
    // keeps the existing PIN unchanged.
    _pinController = TextEditingController();
    _selectedSiteId = s?.assignedSiteId;
    _selectedSiteName = s?.assignedSiteName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  String? _validatePin(String? value) {
    if (_isEditing && (value == null || value.isEmpty)) return null; // keep existing PIN
    if (value == null || value.isEmpty) return 'PIN is required';
    if (!RegExp(r'^\d{4,6}$').hasMatch(value)) return 'PIN must be 4–6 digits';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSiteId == null) {
      AppSnackbar.error(context, 'Please select a site to assign');
      return;
    }
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(supervisorRepositoryProvider);
      final mobile = SupervisorRepository.normalizeMobile(_mobileController.text);

      if (mobile.length != 10) {
        AppSnackbar.error(context, 'Enter a valid 10-digit mobile number');
        setState(() => _isSaving = false);
        return;
      }

      // Adding a new supervisor under a mobile number that's already
      // registered would silently overwrite them (doc id = mobile) —
      // guard against that explicitly rather than letting it happen quietly.
      if (!_isEditing) {
        final existing = await repo.getByMobile(mobile);
        if (existing != null) {
          AppSnackbar.error(context, 'A supervisor with this mobile number already exists');
          setState(() => _isSaving = false);
          return;
        }
      }

      final pinText = _pinController.text.trim();
      final pinHash = pinText.isNotEmpty
          ? SupervisorRepository.hashPin(pinText)
          : widget.existingSupervisor!.pinHash; // unchanged on edit when left blank

      final supervisor = SupervisorModel(
        mobileNumber: mobile,
        name: _nameController.text.trim(),
        pinHash: pinHash,
        assignedSiteId: _selectedSiteId!,
        assignedSiteName: _selectedSiteName ?? '',
        active: widget.existingSupervisor?.active ?? true,
        createdAt: widget.existingSupervisor?.createdAt ?? DateTime.now(),
      );

      if (_isEditing) {
        await repo.update(supervisor);
      } else {
        await repo.add(supervisor);
      }

      if (mounted) {
        AppSnackbar.success(context, _isEditing ? 'Supervisor updated' : 'Supervisor added');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Failed to save: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sitesAsync = ref.watch(allSitesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Supervisor' : 'Add Supervisor')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _nameController,
                  label: 'Name',
                  prefixIcon: Icons.person_outline,
                  validator: (v) => Validators.required(v, field: 'Name'),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _mobileController,
                  label: 'Mobile Number',
                  hint: '10-digit mobile number',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  // Mobile number is the login identity and the
                  // Firestore doc id — locking it on edit avoids
                  // orphaning the old doc (a "change number" would need
                  // to delete+recreate, not update in place).
                  enabled: !_isEditing,
                  validator: Validators.mobile,
                ),
                const SizedBox(height: 14),
                sitesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Failed to load sites: $e'),
                  data: (sites) => DropdownButtonFormField<String>(
                    value: sites.any((s) => s.id == _selectedSiteId) ? _selectedSiteId : null,
                    decoration: const InputDecoration(
                      labelText: 'Assigned Site',
                      prefixIcon: Icon(Icons.location_city_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: sites
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.siteName)))
                        .toList(),
                    onChanged: (value) {
                      final site = sites.firstWhere((s) => s.id == value);
                      setState(() {
                        _selectedSiteId = site.id;
                        _selectedSiteName = site.siteName;
                      });
                    },
                    validator: (v) => v == null ? 'Please select a site' : null,
                  ),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _pinController,
                  label: _isEditing ? 'New PIN (leave blank to keep current)' : 'PIN (4–6 digits)',
                  prefixIcon: Icons.lock_outline,
                  keyboardType: TextInputType.number,
                  obscureText: _obscurePin,
                  validator: _validatePin,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                    child: Text(_obscurePin ? 'Show PIN' : 'Hide PIN'),
                  ),
                ),
                const SizedBox(height: 8),
                if (_isEditing) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    subtitle: const Text('Inactive supervisors can no longer log in'),
                    value: widget.existingSupervisor!.active,
                    onChanged: (value) async {
                      await ref
                          .read(supervisorRepositoryProvider)
                          .setActive(widget.existingSupervisor!.mobileNumber, value);
                      if (mounted) {
                        AppSnackbar.info(context, value ? 'Supervisor reactivated' : 'Supervisor deactivated');
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                AppButton(
                  label: _isEditing ? 'Save Changes' : 'Add Supervisor',
                  onPressed: _save,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
