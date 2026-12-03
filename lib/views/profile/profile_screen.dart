import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/smart_network_image.dart';
import '../auth/login_screen.dart';
import 'edit_profile_screen.dart';

// PROFILE PAGE
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.imagePicker});

  final ImagePicker? imagePicker;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ImagePicker _picker = widget.imagePicker ?? ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    final profileViewModel = context.read<ProfileViewModel>();
    final authViewModel = context.read<AuthViewModel>();
    final user = await profileViewModel.fetchProfile();
    if (!mounted) return;
    if (user != null) {
      authViewModel.syncUser(user);
    }
  }

  // AVATAR PICKER, PREVIEW & UPLOAD
  Future<void> _showImageSourcePicker() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.camera),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    await _pickPreviewAndUploadAvatar(source);
  }

  Future<void> _pickPreviewAndUploadAvatar(ImageSource source) async {
    final profileViewModel = context.read<ProfileViewModel>();
    final authViewModel = context.read<AuthViewModel>();

    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile == null || !mounted) return;

      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;

      final validationError = profileViewModel.validateAvatarFile(
        bytesLength: bytes.length,
        filename: pickedFile.name,
      );
      if (validationError != null) {
        _showSnackBar(validationError, isError: true);
        return;
      }

      final confirmed = await _showAvatarPreviewDialog(
        bytes: bytes,
        filename: pickedFile.name,
      );
      if (confirmed != true || !mounted) return;

      final success = await profileViewModel.uploadAvatar(
        bytes: bytes,
        filename: pickedFile.name,
      );

      if (!mounted) return;

      if (success) {
        if (profileViewModel.profile != null) {
          authViewModel.syncUser(profileViewModel.profile!);
        }
        _showSnackBar(
          profileViewModel.successMessage ?? 'Foto profil berhasil diperbarui.',
          isError: false,
        );
      } else {
        _showSnackBar(
          profileViewModel.errorMessage ?? 'Gagal mengunggah foto profil.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Tidak dapat membuka pemilih gambar.', isError: true);
    }
  }

  Future<bool?> _showAvatarPreviewDialog({
    required Uint8List bytes,
    required String filename,
  }) {
    final sizeKb = (bytes.length / 1024).toStringAsFixed(1);

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Preview Foto Profil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.memory(
                  bytes,
                  width: 140,
                  height: 140,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                filename,
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '$sizeKb KB',
                style: Theme.of(dialogContext).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Upload Foto'),
            ),
          ],
        );
      },
    );
  }

  // AVATAR DELETE
  Future<void> _confirmAndDeleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Profil'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus foto profil saat ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final profileViewModel = context.read<ProfileViewModel>();
    final authViewModel = context.read<AuthViewModel>();
    final success = await profileViewModel.deleteAvatar();

    if (!mounted) return;

    if (success) {
      if (profileViewModel.profile != null) {
        authViewModel.syncUser(profileViewModel.profile!);
      }
      _showSnackBar(
        profileViewModel.successMessage ?? 'Foto profil berhasil dihapus.',
        isError: false,
      );
    } else {
      _showSnackBar(
        profileViewModel.errorMessage ?? 'Gagal menghapus foto profil.',
        isError: true,
      );
    }
  }

  // PROFILE NAVIGATION & LOGOUT
  Future<void> _openEditProfile() async {
    final profileViewModel = context.read<ProfileViewModel>();
    profileViewModel.clearMessages();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
    if (!mounted) return;
    profileViewModel.clearMessages();
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final authViewModel = context.read<AuthViewModel>();
    final profileViewModel = context.read<ProfileViewModel>();
    final success = await authViewModel.logout();

    if (!mounted) return;

    if (success) {
      profileViewModel.clearProfile();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      _showSnackBar(
        authViewModel.errorMessage ?? 'Gagal keluar dari akun.',
        isError: true,
      );
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.success,
        ),
      );
  }

  String _formatGender(String? gender) {
    switch (gender?.toLowerCase()) {
      case 'male':
        return 'Laki-laki';
      case 'female':
        return 'Perempuan';
      default:
        return gender ?? '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: [
          Consumer<ProfileViewModel>(
            builder: (context, profileViewModel, _) {
              return IconButton(
                tooltip: 'Muat Ulang Profil',
                onPressed:
                    profileViewModel.isLoading || profileViewModel.isSubmitting
                    ? null
                    : _loadProfile,
                icon: const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer2<ProfileViewModel, AuthViewModel>(
          builder: (context, profileViewModel, authViewModel, _) {
            final UserModel? user =
                profileViewModel.profile ?? authViewModel.currentUser;

            if (profileViewModel.isLoading && user == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            return RefreshIndicator(
              onRefresh: _loadProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (profileViewModel.isLoading ||
                            profileViewModel.isSubmitting) ...[
                          const LinearProgressIndicator(
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (profileViewModel.errorMessage != null) ...[
                          ErrorBanner(message: profileViewModel.errorMessage!),
                          const SizedBox(height: 16),
                        ],
                        _buildAvatarCard(textTheme, user, profileViewModel),
                        const SizedBox(height: 16),
                        _buildProfileDetailCard(textTheme, user),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: profileViewModel.isSubmitting
                              ? null
                              : _openEditProfile,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit Profil'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed:
                              authViewModel.isLoading ||
                                  profileViewModel.isSubmitting
                              ? null
                              : _handleLogout,
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Keluar dari Akun'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // AVATAR CARD
  Widget _buildAvatarCard(
    TextTheme textTheme,
    UserModel? user,
    ProfileViewModel profileViewModel,
  ) {
    final avatarUrl = user?.avatarUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _ProfileAvatar(avatarUrl: avatarUrl, name: user?.name ?? ''),
            const SizedBox(height: 14),
            Text(
              user?.name ?? '-',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              user?.email ?? '-',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: profileViewModel.isSubmitting
                      ? null
                      : _showImageSourcePicker,
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(avatarUrl != null ? 'Ganti Foto' : 'Upload Foto'),
                ),
                OutlinedButton.icon(
                  onPressed: profileViewModel.isSubmitting
                      ? null
                      : _confirmAndDeleteAvatar,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus Foto'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Format JPG, JPEG, PNG, atau WEBP (maksimal 2 MB)',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // PROFILE DETAILS CARD
  Widget _buildProfileDetailCard(TextTheme textTheme, UserModel? user) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Akun & Profil',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 14),
            _ProfileDetailRow(
              icon: Icons.person_outline,
              label: 'Nama Pengguna',
              value: user?.name ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: user?.email ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.phone_outlined,
              label: 'Nomor Telepon',
              value: user?.phone ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.verified_user_outlined,
              label: 'Role',
              value: user?.roleDisplayLabel ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.badge_outlined,
              label: 'Nama Lengkap',
              value: user?.fullName ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.wc_outlined,
              label: 'Jenis Kelamin',
              value: _formatGender(user?.gender),
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.cake_outlined,
              label: 'Tanggal Lahir',
              value: user?.birthDate ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.location_on_outlined,
              label: 'Alamat',
              value: user?.address ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.location_city_outlined,
              label: 'Kota',
              value: user?.city ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.map_outlined,
              label: 'Provinsi',
              value: user?.province ?? '-',
            ),
            const Divider(height: 20, color: AppColors.border),
            _ProfileDetailRow(
              icon: Icons.markunread_mailbox_outlined,
              label: 'Kode Pos',
              value: user?.postalCode ?? '-',
            ),
          ],
        ),
      ),
    );
  }
}

// PROFILE AVATAR WIDGET
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.avatarUrl, required this.name});

  final String? avatarUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : 'P';

    if (avatarUrl == null || avatarUrl!.isEmpty) {
      return CircleAvatar(
        radius: 44,
        backgroundColor: AppColors.cream,
        child: Text(
          initial,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
        ),
      );
    }

    return ClipOval(
      child: SmartNetworkImage(
        imageUrl: avatarUrl!,
        width: 88,
        height: 88,
        fit: BoxFit.cover,
        placeholder: Container(
          width: 88,
          height: 88,
          color: AppColors.cream,
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
        errorWidget: CircleAvatar(
          radius: 44,
          backgroundColor: AppColors.cream,
          child: Text(
            initial,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// PROFILE DETAIL ROW WIDGET
class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.dark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
