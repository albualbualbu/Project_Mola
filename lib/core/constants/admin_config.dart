// DEDICATED ADMIN CONFIGURATION
// Catatan Keamanan:
// Penetapan admin berbasis email lokal digunakan untuk isolasi pengelolaan
// katalog Puja Elektronik tanpa memakai akun admin bersama pada API.
// Untuk sistem produksi, verifikasi role admin wajib divalidasi oleh backend.
class AdminConfig {
  const AdminConfig._();

  static const String adminEmail = 'admin.puja@elektronik.test';

  static const Set<String> adminEmails = <String>{adminEmail};

  static bool isPujaAdminEmail(String? email) {
    if (email == null) return false;
    final normalized = email.trim().toLowerCase();
    return normalized.isNotEmpty && adminEmails.contains(normalized);
  }
}
