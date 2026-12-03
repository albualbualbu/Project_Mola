import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/user_model.dart';
import '../repositories/profile_repository.dart';

// PROFILE VIEWMODEL
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required this._profileRepository});

  final ProfileRepository _profileRepository;

  static const int maxAvatarSizeBytes = 2 * 1024 * 1024;
  static const List<String> allowedAvatarExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  UserModel? _profile;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  UserModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // LOCAL PROFILE STATE RESET
  void clearProfile() {
    _profile = null;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // FETCH PROFILE
  Future<UserModel?> fetchProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _profileRepository.getProfile();
      _profile = user;
      _isLoading = false;
      notifyListeners();
      return user;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal mengambil data profil dari server.';
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  // UPDATE PROFILE
  Future<bool> updateProfile(Map<String, dynamic> changedFields) async {
    if (changedFields.isEmpty) {
      _errorMessage = 'Tidak ada perubahan data untuk disimpan.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _profileRepository.updateProfile(changedFields);
      await _refreshProfileAfterMutation(fallbackUser: result.user);
      _successMessage = result.message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui profil.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  // UPLOAD AVATAR
  Future<bool> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    final validationError = validateAvatarFile(
      bytesLength: bytes.length,
      filename: filename,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final result = await _profileRepository.uploadAvatar(
        bytes: bytes,
        filename: filename,
      );
      await _refreshProfileAfterMutation(
        fallbackUser: result.avatarUrl != null && _profile != null
            ? _profile!.copyWith(avatarUrl: result.avatarUrl)
            : result.user,
      );
      if (_profile?.avatarUrl == null && result.avatarUrl == null) {
        _errorMessage = 'Upload selesai, tetapi URL foto profil tidak ditemukan pada respons server.';
        _isSubmitting = false;
        notifyListeners();
        return false;
      }
      _successMessage = result.message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mengunggah foto profil.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  // DELETE AVATAR
  Future<bool> deleteAvatar() async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _profileRepository.deleteAvatar();
      await _refreshProfileAfterMutation();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menghapus foto profil.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  // PROFILE SYNC
  Future<void> _refreshProfileAfterMutation({UserModel? fallbackUser}) async {
    try {
      _profile = await _profileRepository.getProfile();
    } catch (_) {
      if (fallbackUser != null) {
        _profile = fallbackUser;
      }
    }
  }

  // FORM & FILE VALIDATION
  String? validateAvatarFile({
    required int bytesLength,
    required String filename,
  }) {
    final extension = filename.contains('.')
        ? filename.split('.').last.toLowerCase().trim()
        : '';

    if (!allowedAvatarExtensions.contains(extension)) {
      return 'Format foto harus JPG, JPEG, PNG, atau WEBP.';
    }

    if (bytesLength <= 0) {
      return 'File foto tidak valid atau kosong.';
    }

    if (bytesLength > maxAvatarSizeBytes) {
      return 'Ukuran foto maksimal 2 MB.';
    }

    return null;
  }

  String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi.';
    }
    if (trimmed.length < 3) {
      return 'Nama minimal 3 karakter.';
    }
    return null;
  }

  String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor telepon wajib diisi.';
    }
    if (!RegExp(r'^[0-9+]{9,15}$').hasMatch(trimmed)) {
      return 'Nomor telepon harus berupa 9–15 digit angka.';
    }
    return null;
  }

  String? validateOptionalPostalCode(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^[0-9]{5}$').hasMatch(trimmed)) {
      return 'Kode pos harus 5 digit angka.';
    }
    return null;
  }
}
