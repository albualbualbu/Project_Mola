import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warung_puja/core/constants/admin_config.dart';
import 'package:warung_puja/core/network/api_client.dart';
import 'package:warung_puja/core/network/api_exception.dart';
import 'package:warung_puja/core/storage/token_storage.dart';
import 'package:warung_puja/main.dart';
import 'package:warung_puja/models/catalog_product_model.dart';
import 'package:warung_puja/models/category_model.dart';
import 'package:warung_puja/models/product_model.dart';
import 'package:warung_puja/models/user_model.dart';
import 'package:warung_puja/repositories/auth_repository.dart';
import 'package:warung_puja/repositories/category_repository.dart';
import 'package:warung_puja/repositories/product_repository.dart';
import 'package:warung_puja/repositories/profile_repository.dart';
import 'package:warung_puja/services/local_catalog_service.dart';
import 'package:warung_puja/viewmodels/catalog_viewmodel.dart';
import 'package:warung_puja/viewmodels/profile_viewmodel.dart';
import 'package:warung_puja/views/manage_menu/api_reference_products_screen.dart';
import 'package:warung_puja/views/manage_menu/category_form_screen.dart';
import 'package:warung_puja/views/manage_menu/manage_categories_screen.dart';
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
  LocalCatalogService? localCatalogService,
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
    localCatalogService: localCatalogService ?? LocalCatalogService(),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'UserModel.fromProfileData mem-parsing data.user + data.profile & AdminConfig',
    () {
      final user = UserModel.fromProfileData(
        userJson: <String, dynamic>{
          'id': 69,
          'name': 'Admin Puja',
          'email': AdminConfig.adminEmail,
          'phone': '081234567890',
          'role': 'customer',
          'is_active': true,
        },
        profileJson: <String, dynamic>{
          'id': 20,
          'user_id': 69,
          'full_name': 'Admin Puja Elektronik',
          'gender': 'male',
          'birth_date': '1998-05-20T00:00:00.000000Z',
          'avatar': 'avatars/foto.png',
          'address': 'Jl. Kartini No. 15',
          'city': 'Bandar Lampung',
          'province': 'Lampung',
          'postal_code': '35111',
        },
      );

      expect(user.isPujaAdmin, isTrue);
      expect(user.isStoreOwner, isTrue);
      expect(user.roleDisplayLabel, 'Admin');
      expect(user.fullName, 'Admin Puja Elektronik');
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
    },
  );

  test(
    'Admin khusus dikenali dari AdminConfig, bukan role admin bersama dari API',
    () {
      const pujaAdmin = UserModel(
        id: 69,
        name: 'Admin Puja',
        email: AdminConfig.adminEmail,
        role: 'customer',
      );
      const sharedApiAdmin = UserModel(
        id: 1,
        name: 'Shared API Admin',
        email: 'admin@tokodemo.test',
        role: 'admin',
      );
      const regularBuyer = UserModel(
        id: 14,
        name: 'Budi',
        email: 'budi@example.com',
        role: 'customer',
      );

      expect(pujaAdmin.isStoreOwner, isTrue);
      expect(pujaAdmin.roleDisplayLabel, 'Admin');
      expect(sharedApiAdmin.isStoreOwner, isFalse);
      expect(sharedApiAdmin.roleDisplayLabel, 'Pembeli');
      expect(regularBuyer.isStoreOwner, isFalse);
      expect(regularBuyer.roleDisplayLabel, 'Pembeli');
    },
  );

  test(
    'Filter kategori dan produk elektronik memisahkan produk non-elektronik secara ketat',
    () {
      const elektronik = CategoryModel(
        id: 1,
        name: 'Elektronik',
        slug: 'elektronik',
      );
      const peralatanRumah = CategoryModel(
        id: 3,
        name: 'Peralatan Rumah',
        slug: 'peralatan-rumah',
      );
      const fashion = CategoryModel(id: 2, name: 'Fashion', slug: 'fashion');
      const photocard = CategoryModel(
        id: 12,
        name: 'Photocard',
        slug: 'photocard',
      );

      expect(elektronik.isRelevantToElectronics, isTrue);
      expect(peralatanRumah.isRelevantToElectronics, isTrue);
      expect(fashion.isRelevantToElectronics, isFalse);
      expect(photocard.isRelevantToElectronics, isFalse);

      const laptop = ProductModel(
        id: 1,
        category: elektronik,
        name: 'Laptop Asus Vivobook 14',
        slug: 'laptop-asus-vivobook-14',
        price: 7500000,
        stock: 10,
      );
      const weverse = ProductModel(
        id: 18,
        category: elektronik,
        name: 'Langganan Weverse BTS',
        slug: 'langganan-weverse-bts',
        price: 350000,
        stock: 5,
      );
      const storageRack = ProductModel(
        id: 11,
        category: peralatanRumah,
        name: 'Multipurpose Storage Rack',
        slug: 'multipurpose-storage-rack',
        price: 150000,
        stock: 12,
      );

      expect(laptop.isRelevantToElectronics, isTrue);
      expect(weverse.isRelevantToElectronics, isFalse);
      expect(storageRack.isRelevantToElectronics, isFalse);
    },
  );

  testWidgets('Splash tanpa token mengarahkan ke Login PUJA ELEKTRONIK', (
    tester,
  ) async {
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

  testWidgets(
    'Splash dengan token valid (pembeli) memanggil GET /profile dan ke Home tanpa badge role',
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
          return _jsonResponse(
            _emptyListPayload('Daftar kategori berhasil diambil.'),
          );
        }
        if (options.path == '/products') {
          return _jsonResponse(
            _emptyListPayload('Daftar produk berhasil diambil.'),
          );
        }
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Budi Santoso!'), findsOneWidget);
      expect(find.text('PEMBELI'), findsNothing);
      expect(find.text('ADMIN'), findsNothing);
      expect(find.text('Dashboard'), findsNothing);
    },
  );

  testWidgets('Splash dengan token ditolak (401) menghapus token dan ke Login', (
    tester,
  ) async {
    final tokenStorage = _InMemoryTokenStorage();
    await tokenStorage.saveToken('14|expired');

    final adapter = _FakeHttpClientAdapter((_) {
      return _jsonResponse(<String, dynamic>{
        'success': false,
        'message': 'Unauthenticated.',
      }, statusCode: 401);
    });

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

    expect(await tokenStorage.getToken(), isNull);
    expect(find.text('Masuk Akun'), findsOneWidget);
  });

  testWidgets(
    'Splash saat gangguan jaringan tetap mempertahankan token lokal',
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
    },
  );

  testWidgets(
    'Navigasi Login -> Register, Register, Login (+GET /profile), dan Logout',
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
          return _jsonResponse(
            _emptyListPayload('Daftar kategori berhasil diambil.'),
          );
        }
        if (options.path == '/products') {
          return _jsonResponse(
            _emptyListPayload('Daftar produk berhasil diambil.'),
          );
        }
        if (options.path == '/logout') {
          expect(options.headers['Authorization'], 'Bearer 14|newtoken');
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Logout berhasil.',
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Daftar di sini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daftar di sini'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar Akun'), findsOneWidget);

      final registerFields = find.byType(TextFormField);
      await tester.enterText(registerFields.at(0), 'Budi Santoso');
      await tester.enterText(registerFields.at(1), 'budi@example.com');
      await tester.enterText(registerFields.at(2), '081234567890');
      await tester.enterText(registerFields.at(3), 'password123');
      await tester.enterText(registerFields.at(4), 'password123');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(await tokenStorage.getToken(), isNull);
      expect(find.text('Masuk Akun'), findsOneWidget);

      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), 'budi@example.com');
      await tester.enterText(loginFields.at(1), 'password123');

      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(await tokenStorage.getToken(), '14|newtoken');
      expect(find.text('Halo, Budi Santoso!'), findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(await tokenStorage.getToken(), isNull);
      expect(find.text('Masuk Akun'), findsOneWidget);
    },
  );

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
          return _jsonResponse(_emptyListPayload('OK'));
        }
        if (options.path == '/products') {
          return _jsonResponse(_emptyListPayload('OK'));
        }
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);
      expect(find.text('Budi Lengkap'), findsOneWidget);
      expect(find.text('1998-05-20'), findsOneWidget);
      expect(find.text('Jl. Diponegoro No. 20'), findsOneWidget);

      await tester.ensureVisible(find.text('Edit Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profil'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Budi Baru');
      await tester.enterText(fields.at(4), 'Jl. Kartini No. 10');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(lastPutBody, <String, dynamic>{
        'name': 'Budi Baru',
        'address': 'Jl. Kartini No. 10',
      });
      expect(find.text('Jl. Kartini No. 10'), findsOneWidget);

      await tester.ensureVisible(find.text('Hapus Foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus Foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Foto profil berhasil dihapus.'), findsOneWidget);
    },
  );

  testWidgets('ProfileScreen menampilkan preview foto sebelum upload avatar', (
    tester,
  ) async {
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
      if (options.path == '/categories' || options.path == '/products') {
        return _jsonResponse(_emptyListPayload('OK'));
      }
      return _jsonResponse(<String, dynamic>{
        'success': false,
      }, statusCode: 404);
    });

    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final fakePicker = _FakeImagePicker(
      _FakeXFile(pngBytes, name: 'avatar_baru.png'),
    );

    await tester.pumpWidget(
      _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
    );
    await tester.pumpAndSettle();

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

    expect(find.text('Preview Foto Profil'), findsOneWidget);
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
    'ProfileViewModel memvalidasi ukuran & ekstensi serta upload avatar',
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
              'profile': <String, dynamic>{'avatar': 'avatars/ok.png'},
            },
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
      dio.httpClientAdapter = adapter;
      final viewModel = ProfileViewModel(
        profileRepository: ProfileRepository(
          apiClient: ApiClient(tokenStorage: tokenStorage, dio: dio),
        ),
      );

      expect(
        await viewModel.uploadAvatar(bytes: <int>[1, 2, 3], filename: 'a.gif'),
        isFalse,
      );
      expect(
        await viewModel.uploadAvatar(
          bytes: List<int>.filled(ProfileViewModel.maxAvatarSizeBytes + 1, 1),
          filename: 'a.jpg',
        ),
        isFalse,
      );
      expect(
        await viewModel.uploadAvatar(
          bytes: <int>[137, 80, 78, 71],
          filename: 'avatar.png',
        ),
        isTrue,
      );
      expect(
        viewModel.profile?.avatarUrl,
        'https://mola.forloop.my.id/storage/avatars/ok.png',
      );
    },
  );

  test(
    'LocalCatalogService memisahkan penyimpanan gambar dan membersihkan key yatim saat hapus',
    () async {
      final service = LocalCatalogService();
      const tinyPngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

      const product = CatalogProductModel(
        id: 'manual_img_1',
        sourceType: CatalogProductSource.manual,
        categoryName: 'Elektronik',
        name: 'Monitor 24 Inch',
        slug: 'monitor-24-inch',
        price: 1850000,
        stock: 5,
        imageBase64: tinyPngBase64,
        createdAt: '2026-12-17T00:00:00Z',
        updatedAt: '2026-12-17T00:00:00Z',
      );

      await service.saveProducts(<CatalogProductModel>[product]);

      final prefs = await SharedPreferences.getInstance();
      final rawIndex = prefs.getString(LocalCatalogService.catalogStorageKey)!;
      expect(rawIndex.contains(tinyPngBase64), isFalse);
      expect(
        prefs.getString('${LocalCatalogService.imageKeyPrefix}manual_img_1'),
        tinyPngBase64,
      );

      final loaded = await service.loadProducts();
      expect(loaded.single.imageBase64, tinyPngBase64);

      await service.saveProducts(<CatalogProductModel>[]);
      expect(
        prefs.containsKey('${LocalCatalogService.imageKeyPrefix}manual_img_1'),
        isFalse,
      );
    },
  );

  test(
    'CatalogViewModel: seeding awal, sorting, filter admin, kategori toko, dan backup export/import',
    () async {
      final catalogVm = CatalogViewModel(
        localCatalogService: LocalCatalogService(),
      );
      await catalogVm.loadCatalog();

      const elektronik = CategoryModel(
        id: 1,
        name: 'Elektronik',
        slug: 'elektronik',
      );
      const fashion = CategoryModel(id: 2, name: 'Fashion', slug: 'fashion');

      final seededCount = await catalogVm.seedInitialProducts(<ProductModel>[
        const ProductModel(
          id: 101,
          category: elektronik,
          name: 'Laptop Asus',
          slug: 'laptop-asus',
          price: 7500000,
          stock: 4,
        ),
        const ProductModel(
          id: 102,
          category: fashion,
          name: 'Kemeja Pria',
          slug: 'kemeja-pria',
          price: 175000,
          stock: 15,
        ),
        const ProductModel(
          id: 103,
          category: elektronik,
          name: 'Headset Gaming',
          slug: 'headset-gaming',
          price: 350000,
          stock: 25,
        ),
      ]);
      expect(seededCount, 2);
      expect(catalogVm.catalogProducts.length, 2);

      // Sorting harga terendah -> tertinggi
      catalogVm.applyFilters(sortOption: CatalogSortOption.priceLowToHigh);
      expect(catalogVm.filteredActiveProducts.first.name, 'Headset Gaming');
      expect(catalogVm.filteredActiveProducts.last.name, 'Laptop Asus');

      // Sorting stok terbanyak
      catalogVm.applyFilters(sortOption: CatalogSortOption.stockHighToLow);
      expect(catalogVm.filteredActiveProducts.first.stock, 25);

      // Kategori toko: tambah, cegah hapus jika masih terpakai, rename cascade, hapus jika kosong
      expect(
        await catalogVm.addStoreCategory(
          name: 'Audio & Studio',
          description: 'Speaker dan mikrofon elektronik',
        ),
        isTrue,
      );
      final audioCat = catalogVm.storeCategories.last;
      expect(
        await catalogVm.addManualProduct(
          categoryName: 'Audio & Studio',
          name: 'Mic Condenser USB',
          price: 450000,
          stock: 0,
          isActive: false,
        ),
        isTrue,
      );
      expect(await catalogVm.deleteStoreCategory(audioCat.id), isFalse);

      expect(
        await catalogVm.updateStoreCategory(
          audioCat.id,
          name: 'Audio Elektronik',
          isActive: true,
        ),
        isTrue,
      );
      expect(catalogVm.catalogProducts.first.categoryName, 'Audio Elektronik');

      // Admin filter status: Nonaktif & Stok Habis
      expect(
        catalogVm
            .filteredAdminProducts(filter: AdminProductFilter.inactive)
            .single
            .name,
        'Mic Condenser USB',
      );
      expect(
        catalogVm
            .filteredAdminProducts(filter: AdminProductFilter.outOfStock)
            .single
            .name,
        'Mic Condenser USB',
      );

      // Ekspor & Impor cadangan ke perangkat baru
      final backupJson = catalogVm.exportCatalogBackup();
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final restoredVm = CatalogViewModel(
        localCatalogService: LocalCatalogService(),
      );
      await restoredVm.loadCatalog();
      expect(restoredVm.catalogProducts, isEmpty);

      expect(await restoredVm.importCatalogBackup(backupJson), isTrue);
      expect(restoredVm.catalogProducts.length, 3);
      expect(
        restoredVm.storeCategories.any((c) => c.name == 'Audio Elektronik'),
        isTrue,
      );
    },
  );

  testWidgets(
    'Admin Puja mengelola produk, kategori, dan Katalog Supplier tanpa mutasi API dosen',
    (tester) async {
      final tokenStorage = _InMemoryTokenStorage();
      await tokenStorage.saveToken('69|admintoken');

      final adapter = _FakeHttpClientAdapter((options) {
        if (options.path == '/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{
                'id': 69,
                'name': 'Admin Puja',
                'email': AdminConfig.adminEmail,
                'role': 'customer',
              },
              'profile': null,
            },
          });
        }
        if (options.path == '/categories' && options.method == 'GET') {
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
            ],
            'pagination': <String, dynamic>{
              'current_page': 1,
              'per_page': 10,
              'total': 2,
              'last_page': 1,
            },
          });
        }
        if (options.path == '/products' && options.method == 'GET') {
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
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildTestApp(tokenStorage: tokenStorage, adapter: adapter),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('ADMIN'), findsNothing);

      // Kelola Kategori lokal
      await tester.tap(find.text('Kelola Kategori'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah Kategori'));
      await tester.pumpAndSettle();

      final catFields = find.byType(TextFormField);
      await tester.enterText(catFields.at(0), 'Audio Elektronik');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Tambah Kategori'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Kategori'));
      await tester.pumpAndSettle();
      expect(find.text('Audio Elektronik'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Impor dari Katalog Supplier
      await tester.tap(find.text('Katalog Supplier'));
      await tester.pumpAndSettle();
      expect(find.text('Smart TV 43 Inch'), findsOneWidget);
      expect(find.text('Kemeja Pria Casual'), findsNothing);

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Ditambahkan'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Kelola Produk -> Tambah, Edit, Hapus
      await tester.tap(find.text('Kelola Produk'));
      await tester.pumpAndSettle();
      expect(find.text('Smart TV 43 Inch'), findsOneWidget);

      await tester.tap(find.text('Tambah Produk'));
      await tester.pumpAndSettle();

      final prodFields = find.byType(TextFormField);
      await tester.enterText(prodFields.at(1), 'Speaker Bluetooth');
      await tester.enterText(prodFields.at(4), '250000');
      await tester.enterText(prodFields.at(5), '10');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Produk'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Speaker Bluetooth'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit Produk').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Speaker Bluetooth Pro',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Perubahan'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Speaker Bluetooth Pro'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus Produk').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Speaker Bluetooth Pro'), findsNothing);

      final mutatedApi = adapter.requests.where(
        (req) =>
            (req.path.startsWith('/products') ||
                req.path.startsWith('/categories')) &&
            req.method != 'GET',
      );
      expect(mutatedApi, isEmpty);
    },
  );

  testWidgets(
    'Pembeli melihat Daftar Produk, urutkan, cari, filter kategori, buka detail, dan ditolak di halaman admin',
    (tester) async {
      final localService = LocalCatalogService();
      await localService.saveProducts(<CatalogProductModel>[
        const CatalogProductModel(
          id: 'api_1',
          sourceType: CatalogProductSource.apiImport,
          apiProductId: 1,
          categoryId: 1,
          categoryName: 'Elektronik',
          name: 'Laptop Asus Vivobook 14',
          slug: 'laptop-asus-vivobook-14',
          sku: 'SKU-0001',
          description: 'Laptop untuk kerja dan kuliah.',
          price: 7500000,
          stock: 12,
          createdAt: '2026-12-16T10:00:00Z',
          updatedAt: '2026-12-16T10:00:00Z',
        ),
        const CatalogProductModel(
          id: 'manual_2',
          sourceType: CatalogProductSource.manual,
          categoryName: 'Aksesoris',
          name: 'Wireless Mouse',
          slug: 'wireless-mouse',
          sku: 'SKU-0016',
          description: 'Mouse wireless hemat daya.',
          price: 125000,
          stock: 45,
          createdAt: '2026-12-16T10:05:00Z',
          updatedAt: '2026-12-16T10:05:00Z',
        ),
      ]);

      final tokenStorage = _InMemoryTokenStorage();
      await tokenStorage.saveToken('14|custtoken');

      final adapter = _FakeHttpClientAdapter((options) {
        if (options.path == '/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'user': <String, dynamic>{
                'id': 14,
                'name': 'Budi Pembeli',
                'email': 'budi@example.com',
                'role': 'customer',
              },
              'profile': null,
            },
          });
        }
        if (options.path == '/categories' || options.path == '/products') {
          return _jsonResponse(_emptyListPayload('OK'));
        }
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      await tester.pumpWidget(
        _buildTestApp(
          tokenStorage: tokenStorage,
          adapter: adapter,
          localCatalogService: localService,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Daftar Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Produk'), findsOneWidget);
      expect(find.text('Laptop Asus Vivobook 14'), findsOneWidget);
      expect(find.text('Wireless Mouse'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'laptop');
      await tester.tap(find.text('Cari'));
      await tester.pumpAndSettle();
      expect(find.text('Laptop Asus Vivobook 14'), findsOneWidget);
      expect(find.text('Wireless Mouse'), findsNothing);

      await tester.tap(find.byTooltip('Bersihkan pencarian'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Aksesoris'));
      await tester.pumpAndSettle();

      expect(find.text('Wireless Mouse'), findsOneWidget);

      await tester.tap(find.text('Wireless Mouse'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Produk'), findsOneWidget);
      expect(find.text('SKU-0016'), findsOneWidget);
      expect(find.byTooltip('Edit Produk'), findsNothing);

      final navigator = Navigator.of(
        tester.element(find.text('Detail Produk')),
      );
      for (final screen in <Widget>[
        const ManageProductsScreen(),
        const ProductFormScreen(),
        const ManageCategoriesScreen(),
        const CategoryFormScreen(),
        const ApiReferenceProductsScreen(),
      ]) {
        navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
        await tester.pumpAndSettle();
        expect(
          find.text('Akses ditolak. Halaman ini hanya dapat diakses Admin.'),
          findsOneWidget,
        );
        navigator.pop();
        await tester.pumpAndSettle();
      }
    },
  );

  test(
    'ApiException membedakan 401 unauthorized, 403 forbidden, dan network error',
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

      final offline = ApiException.fromDioException(
        DioException(
          requestOptions: req,
          type: DioExceptionType.connectionError,
        ),
      );
      expect(offline.isNetworkError, isTrue);
    },
  );

  test(
    'ProductRepository menolak sukses semu jika gambar upload tidak tersimpan di server',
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
        return _jsonResponse(<String, dynamic>{
          'success': false,
        }, statusCode: 404);
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://mola.forloop.my.id/api'));
      dio.httpClientAdapter = adapter;
      final productRepo = ProductRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, dio: dio),
      );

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
    },
  );

  testWidgets(
    'ProductImageBox merender SvgPicture untuk .svg, CachedNetworkImage untuk raster, dan Image.memory untuk base64',
    (tester) async {
      const tinyPngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProductImageBox(
                  imageUrl:
                      'https://mola.forloop.my.id/storage/products/laptop.svg',
                  width: 80,
                  height: 80,
                ),
                ProductImageBox(
                  imageUrl:
                      'https://mola.forloop.my.id/storage/products/mouse.png',
                  width: 80,
                  height: 80,
                ),
                ProductImageBox(
                  imageUrl: null,
                  imageBase64: tinyPngBase64,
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
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Image && widget.image is MemoryImage,
        ),
        findsOneWidget,
      );
    },
  );
}
