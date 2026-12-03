import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

// AUTHENTICATION STATE
enum AuthStatus {
  initial,
  checking,
  authenticated,
  unauthenticated,
  networkError,
}

// AUTHENTICATION VIEWMODEL
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({
    required this._authRepository,
    required this._profileRepository,
    required this._tokenStorage,
  });

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  final TokenStorage _tokenStorage;

  AuthStatus _status = AuthStatus.initial;
  bool _isLoading = false;
  UserModel? _currentUser;
  String? _errorMessage;
  String? _successMessage;

  AuthStatus get status => _status;
  bool get isLoading => _isLoading;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // USER STATE SYNC
  void syncUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  // SESSION CHECK
  Future<void> checkSession() async {
    _status = AuthStatus.checking;
    _errorMessage = null;
    notifyListeners();

    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      final user = await _profileRepository.getProfile();
      _currentUser = user;
      _status = AuthStatus.authenticated;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _tokenStorage.deleteToken();
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        _errorMessage = error.message;
      } else {
        // KEEP TOKEN ON NETWORK ERROR
        _status = AuthStatus.networkError;
        _errorMessage = error.message;
      }
    } catch (_) {
      _status = AuthStatus.networkError;
      _errorMessage = 'Gagal memeriksa sesi. Periksa koneksi internet Anda.';
    }

    notifyListeners();
  }

  // REGISTER
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _successMessage = null;

    try {
      final result = await _authRepository.register(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      _successMessage = result.message;
      _setLoading(false);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftarkan akun.';
    }

    _setLoading(false);
    return false;
  }

  // LOGIN
  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _errorMessage = null;
    _successMessage = null;

    try {
      final result = await _authRepository.login(
        email: email.trim(),
        password: password,
      );

      await _tokenStorage.saveToken(result.token);
      var authenticatedUser = result.user;
      try {
        authenticatedUser = await _profileRepository.getProfile();
      } on ApiException catch (profileError) {
        if (profileError.isUnauthorized) {
          rethrow;
        }
      } catch (_) {}

      _currentUser = authenticatedUser;
      _status = AuthStatus.authenticated;
      _successMessage = result.message;
      _setLoading(false);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mencoba login.';
    }

    _setLoading(false);
    return false;
  }

  // LOGOUT
  Future<bool> logout() async {
    _setLoading(true);
    _errorMessage = null;
    _successMessage = null;

    try {
      final message = await _authRepository.logout();
      await _clearLocalSession();
      _successMessage = message;
      _setLoading(false);
      return true;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearLocalSession();
        _setLoading(false);
        return true;
      }
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal melakukan logout. Periksa koneksi internet Anda.';
    }

    _setLoading(false);
    return false;
  }

  Future<void> _clearLocalSession() async {
    await _tokenStorage.deleteToken();
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // FORM VALIDATION
  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (value.trim().length < 3) {
      return 'Nama lengkap minimal 3 karakter.';
    }
    return null;
  }

  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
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

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (value.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  String? validatePasswordConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password wajib diisi.';
    }
    if (value != password) {
      return 'Konfirmasi password tidak sama.';
    }
    return null;
  }
}
