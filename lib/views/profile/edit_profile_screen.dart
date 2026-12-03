import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../widgets/error_banner.dart';

// EDIT PROFILE PAGE
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final UserModel? _initialUser;
  late final TextEditingController _nameController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _birthDateController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _provinceController;
  late final TextEditingController _postalCodeController;

  String? _initialGender;
  String? _selectedGender;

  @override
  void initState() {
    super.initState();
    _initialUser =
        context.read<ProfileViewModel>().profile ??
        context.read<AuthViewModel>().currentUser;

    _nameController = TextEditingController(text: _initialUser?.name ?? '');
    _fullNameController = TextEditingController(
      text: _initialUser?.fullName ?? '',
    );
    _phoneController = TextEditingController(text: _initialUser?.phone ?? '');
    _birthDateController = TextEditingController(
      text: _initialUser?.birthDate ?? '',
    );
    _addressController = TextEditingController(
      text: _initialUser?.address ?? '',
    );
    _cityController = TextEditingController(text: _initialUser?.city ?? '');
    _provinceController = TextEditingController(
      text: _initialUser?.province ?? '',
    );
    _postalCodeController = TextEditingController(
      text: _initialUser?.postalCode ?? '',
    );

    final rawGender = _initialUser?.gender?.toLowerCase();
    if (rawGender == 'male' || rawGender == 'female') {
      _initialGender = rawGender;
      _selectedGender = rawGender;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final parsed = DateTime.tryParse(_birthDateController.text.trim());
    final initialDate = parsed ?? DateTime(now.year - 20, 1, 1);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(now) ? now : initialDate,
      firstDate: DateTime(1930),
      lastDate: now,
    );

    if (picked == null || !mounted) return;

    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    setState(() {
      _birthDateController.text = '${picked.year}-$month-$day';
    });
  }

  // FORM SUBMISSION & DIFF PAYLOAD
  Map<String, dynamic> _buildChangedFieldsPayload() {
    final payload = <String, dynamic>{};

    void addIfChanged(String key, String currentRaw, String? initialRaw) {
      final current = currentRaw.trim();
      final initial = (initialRaw ?? '').trim();
      if (current != initial) {
        payload[key] = current.isEmpty ? null : current;
      }
    }

    addIfChanged('name', _nameController.text, _initialUser?.name);
    addIfChanged('phone', _phoneController.text, _initialUser?.phone);
    addIfChanged('full_name', _fullNameController.text, _initialUser?.fullName);
    if (_selectedGender != _initialGender) {
      payload['gender'] = _selectedGender;
    }
    addIfChanged(
      'birth_date',
      _birthDateController.text,
      _initialUser?.birthDate,
    );
    addIfChanged('address', _addressController.text, _initialUser?.address);
    addIfChanged('city', _cityController.text, _initialUser?.city);
    addIfChanged('province', _provinceController.text, _initialUser?.province);
    addIfChanged(
      'postal_code',
      _postalCodeController.text,
      _initialUser?.postalCode,
    );

    return payload;
  }

  Future<void> _submitUpdate() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final changedFields = _buildChangedFieldsPayload();
    if (changedFields.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak ada perubahan data untuk disimpan.'),
          ),
        );
      return;
    }

    final profileViewModel = context.read<ProfileViewModel>();
    final authViewModel = context.read<AuthViewModel>();

    final success = await profileViewModel.updateProfile(changedFields);

    if (!mounted || !success) return;

    if (profileViewModel.profile != null) {
      authViewModel.syncUser(profileViewModel.profile!);
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            profileViewModel.successMessage ?? 'Profil berhasil diperbarui.',
          ),
          backgroundColor: AppColors.success,
        ),
      );

    profileViewModel.clearMessages();
    Navigator.of(context).pop();
  }

  // EDIT PROFILE FORM UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Consumer<ProfileViewModel>(
                builder: (context, profileViewModel, _) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (profileViewModel.errorMessage != null) ...[
                              ErrorBanner(
                                message: profileViewModel.errorMessage!,
                              ),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              validator: profileViewModel.validateName,
                              decoration: const InputDecoration(
                                labelText: 'Nama Pengguna',
                                hintText: 'Contoh: Budi',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _fullNameController,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Nama Lengkap',
                                hintText: 'Contoh: Budi Santoso',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              validator: profileViewModel.validatePhone,
                              decoration: const InputDecoration(
                                labelText: 'Nomor Telepon',
                                hintText: '081234567890',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String?>(
                              initialValue: _selectedGender,
                              decoration: const InputDecoration(
                                labelText: 'Jenis Kelamin',
                                prefixIcon: Icon(Icons.wc_outlined),
                              ),
                              items: const [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('Belum dipilih'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'male',
                                  child: Text('Laki-laki'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'female',
                                  child: Text('Perempuan'),
                                ),
                              ],
                              onChanged: profileViewModel.isSubmitting
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _selectedGender = value;
                                      });
                                    },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _birthDateController,
                              readOnly: true,
                              enabled: !profileViewModel.isSubmitting,
                              onTap: _pickBirthDate,
                              decoration: InputDecoration(
                                labelText: 'Tanggal Lahir',
                                hintText: 'YYYY-MM-DD',
                                prefixIcon: const Icon(Icons.cake_outlined),
                                suffixIcon: _birthDateController.text.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Hapus tanggal',
                                        icon: const Icon(Icons.clear),
                                        onPressed: profileViewModel.isSubmitting
                                            ? null
                                            : () {
                                                setState(() {
                                                  _birthDateController.clear();
                                                });
                                              },
                                      )
                                    : const Icon(Icons.calendar_today_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _addressController,
                              maxLines: 2,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Alamat',
                                hintText: 'Jl. Diponegoro No. 20',
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _cityController,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Kota / Kabupaten',
                                hintText: 'Bandar Lampung',
                                prefixIcon: Icon(Icons.location_city_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _provinceController,
                              textInputAction: TextInputAction.next,
                              enabled: !profileViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Provinsi',
                                hintText: 'Lampung',
                                prefixIcon: Icon(Icons.map_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _postalCodeController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              enabled: !profileViewModel.isSubmitting,
                              validator:
                                  profileViewModel.validateOptionalPostalCode,
                              onFieldSubmitted: (_) => _submitUpdate(),
                              decoration: const InputDecoration(
                                labelText: 'Kode Pos',
                                hintText: '35111',
                                prefixIcon: Icon(
                                  Icons.markunread_mailbox_outlined,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: profileViewModel.isSubmitting
                                    ? null
                                    : _submitUpdate,
                                child: profileViewModel.isSubmitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.white,
                                        ),
                                      )
                                    : const Text('Simpan Perubahan'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
