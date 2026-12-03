import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:warung_puja/core/network/api_client.dart';
import 'package:warung_puja/core/network/api_exception.dart';
import 'package:warung_puja/core/storage/token_storage.dart';
import 'package:warung_puja/main.dart';
import 'package:warung_puja/models/user_model.dart';
import 'package:warung_puja/repositories/auth_repository.dart';
import 'package:warung_puja/repositories/category_repository.dart';
import 'package:warung_puja/repositories/product_repository.dart';
import 'package:warung_puja/repositories/profile_repository.dart';
import 'package:warung_puja/viewmodels/profile_viewmodel.dart';
import 'package:warung_puja/views/manage_menu/manage_products_screen.dart';
import 'package:warung_puja/views/manage_menu/product_form_screen.dart';
import 'package:warung_puja/views/profile/profile_screen.dart';
import 'package:warung_puja/widgets/product_image_box.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? _token;

  @override
  Future<void> saveToken(String token) async {
    _token = token;
  }

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> deleteToken() async {
    _token = null;
  }
}

class _FakeXFile extends XFile {
  _FakeXFile(this._bytes, {required String name}) : super(name);

  final Uint8List _bytes;

  @override
  String get name => path;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;
}

class _FakeImagePicker extends ImagePicker {
  _FakeImagePicker(this._file);

  final XFile? _file;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    return _file;
  }
}

typedef _RequestHandler = ResponseBody Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._handler);

  final _RequestHandler _handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _emptyListPayload(String message) {
  return <String, dynamic>{
    'success': true,
    'message': message,
    'data': <dynamic>[],
    'pagination': <String, dynamic>{
      'current_page': 1,
      'per_page': 10,
      'total': 0,
      'last_page': 1,
    },
  };
}

PujaElektronikApp _buildTestApp({
  required TokenStorage tokenStorage,
  required _FakeHttpClientAdapter adapter,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
  dio.httpClientAdapter = adapter;

  final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
  return PujaElektronikApp(
    tokenStorage: tokenStorage,
    apiClient: apiClient,
    authRepository: AuthRepository(apiClient: apiClient),
    profileRepository: ProfileRepository(apiClient: apiClient),
    categoryRepository: CategoryRepository(apiClient: apiClient),
    productRepository: ProductRepository(apiClient: apiClient),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('UserModel.fromProfileData mem-parsing data.user + data.profile & URL avatar',
      () {
    final user = UserModel.fromProfileData(
      userJson: <String, dynamic>{
        'id': 26,
        'name': 'Budi',
        'email': 'budi@example.com',
        'phone': '081234567890',
        'role': 'admin',
        'is_active': true,
      },
      profileJson: <String, dynamic>{
        'id': 20,
        'user_id': 26,
        'full_name': 'Budi Santoso',
        'gender': 'male',
        'birth_date': '1998-05-20T00:00:00.000000Z',
        'avatar': 'avatars/foto.png',
        'address': 'Jl. Kartini No. 15',
        'city': 'Bandar Lampung',
        'province': 'Lampung',
        'postal_code': '35111',
      },
    );

    expect(user.isStoreOwner, isTrue);
    expect(user.roleDisplayLabel, 'Pemilik Toko');
    expect(user.fullName, 'Budi Santoso');
    expect(user.gender, 'male');
    expect(user.birthDate, '1998-05-20');
    expect(user.address, 'Jl. Kartini No. 15');
    expect(user.city, 'Bandar Lampung');
    expect(user.province, 'Lampung');
    expect(user.postalCode, '35111');
    expect(
      user.avatarUrl,
      'https://mola.forloop.my.id/storage/avatars/foto.png',
    );
  });

  testWidgets('Splash tanpa token mengarahkan ke Login PUJA ELEKTRONIK',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse(<String, dynamic>{'success': true}),
    );

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(find.text('PUJA ELEKTRONIK'), findsOneWidget);
    expect(find.text('Solusi Elektronik untuk Kebutuhan Anda'), findsOneWidget);
    expect(find.text('Masuk Akun'), findsOneWidget);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('Splash dengan token valid (customer) memanggil GET /profile dan ke Home',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    final adapter = _FakeHttpClientAdapter((options) {
      expect(options.headers['api-key'], 'moL@-2026');
      expect(options.headers['Authorization'], 'Bearer 14|validtoken');
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Profil berhasil diambil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
              'phone': '081234567890',
              'role': 'customer',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(_emptyListPayload('Daftar kategori berhasil diambil.'));
      }
      if (options.path == '/products') {
        return _jsonResponse(_emptyListPayload('Daftar produk berhasil diambil.'));
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi Santoso!'), findsOneWidget);
    expect(find.text('PEMBELI'), findsOneWidget);
    expect(find.text('Menu Pengelolaan Pemilik Toko'), findsNothing);
  });

  testWidgets('Splash dengan token ditolak (401) menghapus token dan ke Login',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|expired');

    final adapter = _FakeHttpClientAdapter((_) {
      return _jsonResponse(
        <String, dynamic>{'success': false, 'message': 'Unauthenticated.'},
        statusCode: 401,
      );
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(await tokenStorage.getToken(), isNull);
    expect(find.text('Masuk Akun'), findsOneWidget);
  });

  testWidgets('Splash saat gangguan jaringan tetap mempertahankan token lokal',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|offline');

    final adapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(await tokenStorage.getToken(), '14|offline');
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('Navigasi Login -> Register, Register, Login (+GET /profile), dan Logout',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/register') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Registrasi berhasil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
              'role': 'customer',
            },
          },
        });
      }
      if (options.path == '/login') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Login berhasil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
            'token': '14|newtoken',
            'token_type': 'Bearer',
          },
        });
      }
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Profil berhasil diambil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
              'phone': '081234567890',
              'role': 'customer',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(_emptyListPayload('Daftar kategori berhasil diambil.'));
      }
      if (options.path == '/products') {
        return _jsonResponse(_emptyListPayload('Daftar produk berhasil diambil.'));
      }
      if (options.path == '/logout') {
        expect(options.headers['Authorization'], 'Bearer 14|newtoken');
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Logout berhasil.',
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    // Navigasi ke Register
    await tester.ensureVisible(find.text('Daftar di sini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar di sini'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Akun'), findsOneWidget);

    // Isi form Register
    final registerFields = find.byType(TextFormField);
    await tester.enterText(registerFields.at(0), 'Budi Santoso');
    await tester.enterText(registerFields.at(1), 'budi@example.com');
    await tester.enterText(registerFields.at(2), '081234567890');
    await tester.enterText(registerFields.at(3), 'password123');
    await tester.enterText(registerFields.at(4), 'password123');

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    // Register tidak menyimpan token dan kembali ke Login
    expect(await tokenStorage.getToken(), isNull);
    expect(find.text('Masuk Akun'), findsOneWidget);

    // Isi form Login
    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'budi@example.com');
    await tester.enterText(loginFields.at(1), 'password123');

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Token tersimpan, GET /profile dipanggil, dan diarahkan ke Home
    expect(await tokenStorage.getToken(), '14|newtoken');
    expect(find.text('Halo, Budi Santoso!'), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.text('Halo, Budi Santoso!'))).canPop(),
      isFalse,
    );

    // Logout via AppBar button
    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();

    expect(await tokenStorage.getToken(), isNull);
    expect(find.text('Masuk Akun'), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.text('Masuk Akun'))).canPop(),
      isFalse,
    );
  });

  testWidgets('Login ditolak jika response tidak menyertakan token',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/login') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Login berhasil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'budi@example.com');
    await tester.enterText(loginFields.at(1), 'password123');

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(await tokenStorage.getToken(), isNull);
    expect(find.text('Masuk Akun'), findsOneWidget);
    expect(
      find.text('Token autentikasi tidak ditemukan pada response server.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Profil: tampil data.profile, Edit Profil hanya kirim field berubah, dan Hapus Avatar',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    String currentName = 'Budi Santoso';
    String currentAddress = 'Jl. Diponegoro No. 20';
    Map<String, dynamic>? lastPutBody;

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Profil berhasil diambil.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': currentName,
              'email': 'budi@example.com',
              'phone': '081234567890',
              'role': 'customer',
              'is_active': true,
            },
            'profile': <String, dynamic>{
              'id': 20,
              'user_id': 14,
              'full_name': 'Budi Lengkap',
              'gender': 'male',
              'birth_date': '1998-05-20T00:00:00.000000Z',
              'avatar': null,
              'address': currentAddress,
              'city': 'Bandar Lampung',
              'province': 'Lampung',
              'postal_code': '35111',
            },
          },
        });
      }
      if (options.path == '/profile' && options.method == 'PUT') {
        lastPutBody = Map<String, dynamic>.from(
          options.data as Map<String, dynamic>,
        );
        currentName = lastPutBody!['name'] as String;
        currentAddress = lastPutBody!['address'] as String;
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Profil berhasil diperbarui.',
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': currentName,
              'email': 'budi@example.com',
              'phone': '081234567890',
              'role': 'customer',
              'is_active': true,
            },
            'profile': <String, dynamic>{
              'id': 20,
              'user_id': 14,
              'full_name': 'Budi Lengkap',
              'gender': 'male',
              'birth_date': '1998-05-20T00:00:00.000000Z',
              'avatar': null,
              'address': currentAddress,
              'city': 'Bandar Lampung',
              'province': 'Lampung',
              'postal_code': '35111',
            },
          },
        });
      }
      if (options.path == '/profile/avatar' && options.method == 'DELETE') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Foto profil berhasil dihapus.',
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(_emptyListPayload('Daftar kategori berhasil diambil.'));
      }
      if (options.path == '/products') {
        return _jsonResponse(_emptyListPayload('Daftar produk berhasil diambil.'));
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    // Masuk ke halaman Profil Saya dari AppBar Home
    await tester.tap(find.byTooltip('Profil Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('Budi Lengkap'), findsOneWidget);
    expect(find.text('1998-05-20'), findsOneWidget);
    expect(find.text('Jl. Diponegoro No. 20'), findsOneWidget);
    expect(find.text('Bandar Lampung'), findsOneWidget);
    expect(find.text('Lampung'), findsOneWidget);
    expect(find.text('35111'), findsOneWidget);

    // Buka Edit Profil
    await tester.ensureVisible(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profil'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi Baru');
    await tester.enterText(fields.at(4), 'Jl. Kartini No. 10');

    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    // Pastikan hanya field yang berubah yang dikirim ke PUT /profile
    expect(lastPutBody, <String, dynamic>{
      'name': 'Budi Baru',
      'address': 'Jl. Kartini No. 10',
    });

    // Setelah PUT /profile, UI diperbarui dari GET /profile
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('Budi Baru'), findsWidgets);
    expect(find.text('Jl. Kartini No. 10'), findsOneWidget);

    // Hapus Avatar (DELETE /profile/avatar)
    await tester.ensureVisible(find.text('Hapus Foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Foto'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Foto profil berhasil dihapus.'), findsOneWidget);
  });

  testWidgets('ProfileScreen menampilkan preview foto sebelum upload avatar',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    bool uploaded = false;
    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi',
              'email': 'budi@example.com',
              'role': 'customer',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/profile/avatar' && options.method == 'POST') {
        expect(options.data, isA<FormData>());
        final formData = options.data as FormData;
        expect(formData.files.any((entry) => entry.key == 'avatar'), isTrue);
        uploaded = true;
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Foto profil berhasil diperbarui.',
          'data': <String, dynamic>{
            'avatar': 'avatars/test.png',
            'avatar_url': 'https://mola.forloop.my.id/storage/avatars/test.png',
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    // 1x1 valid PNG bytes
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final fakePicker = _FakeImagePicker(
      _FakeXFile(pngBytes, name: 'avatar_baru.png'),
    );

    final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
    dio.httpClientAdapter = adapter;
    final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);

    await tester.pumpWidget(
      PujaElektronikApp(
        tokenStorage: tokenStorage,
        apiClient: apiClient,
        authRepository: AuthRepository(apiClient: apiClient),
        profileRepository: ProfileRepository(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    // Push ProfileScreen dengan fakePicker dari HomeScreen
    final navigator = Navigator.of(tester.element(find.text('Halo, Budi!')));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(imagePicker: fakePicker),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload Foto'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    // Pastikan dialog Preview muncul sebelum upload dijalankan
    expect(find.text('Preview Foto Profil'), findsOneWidget);
    expect(find.text('avatar_baru.png'), findsOneWidget);
    expect(uploaded, isFalse);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Upload Foto'),
      ),
    );
    await tester.pumpAndSettle();

    expect(uploaded, isTrue);
  });

  test(
      'ProfileViewModel memvalidasi ukuran & ekstensi serta mengirim FormData avatar',
      () async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    bool avatarUploaded = false;
    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile/avatar' && options.method == 'POST') {
        expect(options.data, isA<FormData>());
        final formData = options.data as FormData;
        expect(formData.files.any((entry) => entry.key == 'avatar'), isTrue);
        avatarUploaded = true;
        return _jsonResponse(<String, dynamic>{'success': true});
      }
      if (options.path == '/profile' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
            'profile': null,
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
    dio.httpClientAdapter = adapter;
    final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
    final viewModel = ProfileViewModel(
      profileRepository: ProfileRepository(apiClient: apiClient),
    );

    final invalidExt = await viewModel.uploadAvatar(
      bytes: <int>[1, 2, 3],
      filename: 'foto.gif',
    );
    expect(invalidExt, isFalse);
    expect(
      viewModel.errorMessage,
      'Format foto harus JPG, JPEG, PNG, atau WEBP.',
    );

    final tooLarge = await viewModel.uploadAvatar(
      bytes: List<int>.filled(ProfileViewModel.maxAvatarSizeBytes + 1, 1),
      filename: 'foto.jpg',
    );
    expect(tooLarge, isFalse);
    expect(viewModel.errorMessage, 'Ukuran foto maksimal 2 MB.');

    final validUpload = await viewModel.uploadAvatar(
      bytes: <int>[137, 80, 78, 71],
      filename: 'avatar.png',
    );
    expect(validUpload, isFalse);
    expect(
      viewModel.errorMessage,
      'Upload selesai, tetapi URL foto profil tidak ditemukan pada respons server.',
    );
    expect(avatarUploaded, isTrue);
  });

  test(
      'ProfileViewModel.uploadAvatar sukses bila respons mengembalikan avatar_url',
      () async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile/avatar' && options.method == 'POST') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Foto profil berhasil diperbarui.',
          'data': <String, dynamic>{
            'avatar': 'avatars/ok.png',
            'avatar_url': 'https://mola.forloop.my.id/storage/avatars/ok.png',
          },
        });
      }
      if (options.path == '/profile' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
            'profile': <String, dynamic>{
              'avatar': 'avatars/ok.png',
            },
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
    dio.httpClientAdapter = adapter;
    final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
    final viewModel = ProfileViewModel(
      profileRepository: ProfileRepository(apiClient: apiClient),
    );

    final ok = await viewModel.uploadAvatar(
      bytes: <int>[137, 80, 78, 71],
      filename: 'avatar.png',
    );
    expect(ok, isTrue);
    expect(
      viewModel.profile?.avatarUrl,
      'https://mola.forloop.my.id/storage/avatars/ok.png',
    );
  });

  testWidgets(
      'Katalog Elektronik: sembunyikan kategori non-elektronik, pencarian, filter, pagination, dan detail',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|validtoken');

    final laptop = <String, dynamic>{
      'id': 1,
      'category': <String, dynamic>{
        'id': 1,
        'name': 'Elektronik',
        'slug': 'elektronik',
      },
      'name': 'Laptop Asus Vivobook 14',
      'slug': 'laptop-asus-vivobook-14',
      'sku': 'SKU-0001',
      'description': 'Laptop untuk kerja dan kuliah.',
      'price': '7500000.00',
      'stock': 12,
      'weight': '1450.00',
      'image': 'products/laptop.svg',
      'image_url': 'https://mola.forloop.my.id/storage/products/laptop.svg',
      'is_active': true,
    };
    final kemeja = <String, dynamic>{
      'id': 6,
      'category': <String, dynamic>{
        'id': 2,
        'name': 'Fashion',
        'slug': 'fashion',
      },
      'name': 'Kemeja Pria Casual',
      'slug': 'kemeja-pria-casual',
      'sku': 'SKU-0006',
      'description': 'Bukan produk elektronik.',
      'price': '175000.00',
      'stock': 35,
      'weight': '300.00',
      'is_active': true,
    };
    final mouse = <String, dynamic>{
      'id': 16,
      'category': <String, dynamic>{
        'id': 4,
        'name': 'Aksesoris',
        'slug': 'aksesoris',
      },
      'name': 'Wireless Mouse',
      'slug': 'wireless-mouse',
      'sku': 'SKU-0016',
      'description': 'Mouse wireless hemat daya.',
      'price': '125000.00',
      'stock': 45,
      'weight': '120.00',
      'is_active': true,
    };

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi',
              'email': 'budi@example.com',
              'role': 'customer',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <dynamic>[
            <String, dynamic>{
              'id': 1,
              'name': 'Elektronik',
              'slug': 'elektronik',
              'description': 'Produk elektronik dan laptop.',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 2,
              'name': 'Fashion',
              'slug': 'fashion',
              'description': 'Pakaian dan tas.',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 4,
              'name': 'Aksesoris',
              'slug': 'aksesoris',
              'description': 'Aksesoris komputer dan perangkat mobile.',
              'is_active': true,
            },
          ],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': 3,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/products') {
        final page = options.queryParameters['page'] ?? 1;
        if (page == 2) {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'data': <dynamic>[mouse],
            'pagination': <String, dynamic>{
              'current_page': 2,
              'per_page': 2,
              'total': 3,
              'last_page': 2,
            },
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <dynamic>[laptop, kemeja],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 2,
            'total': 3,
            'last_page': 2,
          },
        });
      }
      if (options.path == '/products/search') {
        expect(options.queryParameters['keyword'], 'laptop');
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'keyword': 'laptop',
          'data': <dynamic>[laptop],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': 1,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/products/category/4') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <dynamic>[mouse],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': 1,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/products/16') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': mouse,
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    // Kategori Fashion tidak tampil di Home maupun Katalog
    expect(find.text('Elektronik'), findsWidgets);
    expect(find.text('Fashion'), findsNothing);
    expect(find.text('Kemeja Pria Casual'), findsNothing);

    // Buka Katalog Produk dari AppBar
    await tester.tap(find.byTooltip('Katalog Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(find.text('Laptop Asus Vivobook 14'), findsOneWidget);
    expect(find.text('Kemeja Pria Casual'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Fashion'), findsNothing);

    // Uji Pagination ("Muat Lebih Banyak")
    await tester.ensureVisible(find.text('Muat Lebih Banyak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat Lebih Banyak'));
    await tester.pumpAndSettle();

    expect(find.text('Wireless Mouse'), findsOneWidget);

    // Uji Pencarian (/products/search?keyword=laptop)
    await tester.enterText(find.byType(TextField).first, 'laptop');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();

    expect(find.text('Laptop Asus Vivobook 14'), findsOneWidget);
    expect(find.text('Wireless Mouse'), findsNothing);

    // Bersihkan pencarian lalu Filter Kategori Aksesoris (/products/category/4)
    await tester.tap(find.byTooltip('Bersihkan pencarian'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Aksesoris'));
    await tester.pumpAndSettle();

    expect(find.text('Wireless Mouse'), findsOneWidget);
    expect(find.text('Rp 125.000'), findsOneWidget);

    // Buka Detail Produk (/products/16)
    await tester.tap(find.text('Wireless Mouse'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Produk'), findsOneWidget);
    expect(find.text('Mouse wireless hemat daya.'), findsOneWidget);
    expect(find.text('SKU-0016'), findsOneWidget);
  });

  testWidgets('Pemilik Toko (role admin) dapat melakukan CRUD Produk dan Kategori',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('1|admintoken');

    final categories = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 1,
        'name': 'Elektronik',
        'slug': 'elektronik',
        'is_active': true,
      },
    ];
    final products = <Map<String, dynamic>>[];

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 1,
              'name': 'Puja Owner',
              'email': 'owner@pujaelektronik.id',
              'role': 'admin',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': categories,
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': categories.length,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/categories' && options.method == 'POST') {
        final body = options.data as Map<String, dynamic>;
        categories.add(<String, dynamic>{
          'id': 2,
          'name': body['name'],
          'slug': body['slug'],
          'is_active': body['is_active'],
        });
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Kategori berhasil dibuat.',
        });
      }
      if (options.path == '/products' && options.method == 'GET') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': products,
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': products.length,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/products' && options.method == 'POST') {
        final body = options.data as Map<String, dynamic>;
        products.add(<String, dynamic>{
          'id': 10,
          'category': categories.first,
          'name': body['name'],
          'slug': body['slug'],
          'price': '${body['price']}.00',
          'stock': body['stock'],
          'is_active': body['is_active'],
        });
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Produk berhasil ditambahkan.',
        });
      }
      if (options.path == '/products/10' && options.method == 'PUT') {
        final body = options.data as Map<String, dynamic>;
        products[0]['name'] = body['name'];
        products[0]['price'] = '${body['price']}.00';
        products[0]['stock'] = body['stock'];
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Produk berhasil diperbarui.',
        });
      }
      if (options.path == '/products/10' && options.method == 'DELETE') {
        products.removeWhere((p) => p['id'] == 10);
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Produk berhasil dihapus.',
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(find.text('PEMILIK TOKO'), findsOneWidget);
    expect(find.text('Menu Pengelolaan Pemilik Toko'), findsOneWidget);

    // Kelola Kategori -> Tambah Kategori
    await tester.tap(find.text('Kelola Kategori'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Kategori'));
    await tester.pumpAndSettle();

    final catFields = find.byType(TextFormField);
    await tester.enterText(catFields.at(0), 'Audio & Speaker');
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Tambah Kategori'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Kategori'));
    await tester.pumpAndSettle();

    expect(find.text('Audio & Speaker'), findsOneWidget);

    // Kembali ke Home -> Kelola Produk -> Tambah, Edit, dan Hapus Produk
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kelola Produk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    final prodFields = find.byType(TextFormField);
    await tester.enterText(prodFields.at(0), 'Speaker Bluetooth');
    await tester.enterText(prodFields.at(3), '250000');
    await tester.enterText(prodFields.at(4), '10');

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Tambah Produk'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Speaker Bluetooth'), findsOneWidget);

    // Edit Produk
    await tester.tap(find.byTooltip('Edit Produk'));
    await tester.pumpAndSettle();
    final editFields = find.byType(TextFormField);
    await tester.enterText(editFields.at(0), 'Speaker Bluetooth Pro');
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Speaker Bluetooth Pro'), findsOneWidget);

    // Hapus Produk
    await tester.tap(find.byTooltip('Hapus Produk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Speaker Bluetooth Pro'), findsNothing);
  });

  test('ApiException membedakan 401 unauthorized, 403 forbidden, dan network error',
      () {
    final req = RequestOptions(path: '/products');

    final unauth = ApiException.fromDioException(
      DioException(
        requestOptions: req,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 401,
          data: <String, dynamic>{'message': 'Unauthenticated.'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );
    expect(unauth.isUnauthorized, isTrue);
    expect(unauth.isForbidden, isFalse);

    final forbidden = ApiException.fromDioException(
      DioException(
        requestOptions: req,
        response: Response<dynamic>(
          requestOptions: req,
          statusCode: 403,
          data: <String, dynamic>{'message': 'Forbidden.'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );
    expect(forbidden.isForbidden, isTrue);
    expect(forbidden.isUnauthorized, isFalse);

    final offline = ApiException.fromDioException(
      DioException(
        requestOptions: req,
        type: DioExceptionType.connectionError,
      ),
    );
    expect(offline.isNetworkError, isTrue);
  });

  testWidgets('Pelanggan ditolak saat membuka halaman pengelolaan Pemilik Toko',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|custtoken');

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 14,
              'name': 'Budi Pelanggan',
              'email': 'budi@example.com',
              'role': 'customer',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(_emptyListPayload('OK'));
      }
      if (options.path == '/products' && options.method == 'GET') {
        return _jsonResponse(_emptyListPayload('OK'));
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    final navigator =
        Navigator.of(tester.element(find.text('Halo, Budi Pelanggan!')));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ManageProductsScreen()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Akses ditolak. Fitur ini hanya tersedia untuk Pemilik Toko.'),
      findsOneWidget,
    );

    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ProductFormScreen()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Akses ditolak. Fitur ini hanya tersedia untuk Pemilik Toko.'),
      findsOneWidget,
    );
  });

  test('Backend menolak request CRUD produk dari non-admin dengan 403 Forbidden',
      () async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|custtoken');

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/products' && options.method == 'POST') {
        return _jsonResponse(
          <String, dynamic>{
            'success': false,
            'message': 'Akses admin diperlukan.',
          },
          statusCode: 403,
        );
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
    dio.httpClientAdapter = adapter;
    final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
    final productRepo = ProductRepository(apiClient: apiClient);

    await expectLater(
      productRepo.createProduct(
        categoryId: 1,
        name: 'Test',
        slug: 'test',
        price: 1000,
        stock: 1,
      ),
      throwsA(
        isA<ApiException>().having((e) => e.isForbidden, 'isForbidden', isTrue),
      ),
    );
  });

  testWidgets('ProductImageBox merender SvgPicture untuk .svg dan CachedNetworkImage untuk raster',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ProductImageBox(
                imageUrl: 'https://mola.forloop.my.id/storage/products/laptop.svg',
                width: 80,
                height: 80,
              ),
              ProductImageBox(
                imageUrl: 'https://mola.forloop.my.id/storage/products/mouse.png',
                width: 80,
                height: 80,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsOneWidget);
  });

  test('UserModel.roleDisplayLabel memetakan admin -> Pemilik Toko dan customer -> Pembeli',
      () {
    const adminUser = UserModel(
      id: 1,
      name: 'Owner',
      email: 'owner@test.id',
      role: 'admin',
    );
    const customerUser = UserModel(
      id: 2,
      name: 'Buyer',
      email: 'buyer@test.id',
      role: 'customer',
    );

    expect(adminUser.isStoreOwner, isTrue);
    expect(adminUser.roleDisplayLabel, 'Pemilik Toko');
    expect(customerUser.isStoreOwner, isFalse);
    expect(customerUser.roleDisplayLabel, 'Pembeli');
  });

  testWidgets(
      'Kelola Produk & Dropdown Form Produk hanya menampilkan kategori elektronik',
      (tester) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('1|admintoken');

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/profile') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'user': <String, dynamic>{
              'id': 1,
              'name': 'Admin Toko',
              'email': 'admin@tokodemo.test',
              'role': 'admin',
            },
            'profile': null,
          },
        });
      }
      if (options.path == '/categories') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <dynamic>[
            <String, dynamic>{
              'id': 1,
              'name': 'Elektronik',
              'slug': 'elektronik',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 2,
              'name': 'Fashion',
              'slug': 'fashion',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 3,
              'name': 'Peralatan Rumah',
              'slug': 'peralatan-rumah',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 4,
              'name': 'Aksesoris',
              'slug': 'aksesoris',
              'description': 'Aksesoris komputer dan perangkat mobile.',
              'is_active': true,
            },
          ],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': 4,
            'last_page': 1,
          },
        });
      }
      if (options.path == '/products') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <dynamic>[
            <String, dynamic>{
              'id': 1,
              'category': <String, dynamic>{
                'id': 1,
                'name': 'Elektronik',
                'slug': 'elektronik',
              },
              'name': 'Smart TV 43 Inch',
              'slug': 'smart-tv-43-inch',
              'price': '4200000.00',
              'stock': 8,
              'is_active': true,
            },
            <String, dynamic>{
              'id': 6,
              'category': <String, dynamic>{
                'id': 2,
                'name': 'Fashion',
                'slug': 'fashion',
              },
              'name': 'Kemeja Pria Casual',
              'slug': 'kemeja-pria-casual',
              'price': '175000.00',
              'stock': 35,
              'is_active': true,
            },
          ],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'per_page': 10,
            'total': 2,
            'last_page': 1,
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    // Masuk ke Kelola Produk
    await tester.tap(find.text('Kelola Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Smart TV 43 Inch'), findsOneWidget);
    expect(find.text('Kemeja Pria Casual'), findsNothing);

    // Buka Form Tambah Produk dan periksa dropdown kategori
    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();

    expect(find.text('Elektronik'), findsWidgets);
    expect(find.text('Peralatan Rumah'), findsWidgets);
    expect(find.text('Aksesoris'), findsWidgets);
    expect(find.text('Fashion'), findsNothing);
  });

  test('ProductRepository menolak sukses semu jika gambar upload tidak tersimpan di server',
      () async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('1|admintoken');

    final adapter = _FakeHttpClientAdapter((options) {
      if (options.path == '/products' && options.method == 'POST') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Produk berhasil ditambahkan.',
          'data': <String, dynamic>{
            'id': 30,
            'name': 'Charger Test',
            'slug': 'charger-test',
            'price': '50000.00',
            'stock': 10,
            'image': null,
            'image_url': null,
            'is_active': true,
          },
        });
      }
      return _jsonResponse(<String, dynamic>{'success': false}, statusCode: 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
    dio.httpClientAdapter = adapter;
    final apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
    final productRepo = ProductRepository(apiClient: apiClient);

    await expectLater(
      productRepo.createProduct(
        categoryId: 1,
        name: 'Charger Test',
        slug: 'charger-test',
        price: 50000,
        stock: 10,
        imageBytes: <int>[137, 80, 78, 71],
        imageFilename: 'charger.png',
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('URL gambar tidak ditemukan'),
        ),
      ),
    );
  });
}
