// DEDICATED ADMIN CONFIGURATION (COURSEWORK DEMO)
// Catatan Keamanan: Konfigurasi email admin lokal ini hanya digunakan untuk
// kebutuhan demonstrasi tugas agar aplikasi Puja Elektronik memiliki admin
// mandiri tanpa memakai akun admin bersama pada API dosen. Pada sistem produksi
// nyata, verifikasi hak akses admin wajib divalidasi oleh backend/server.
class AdminConfig {
  AdminConfig._();

  static const String adminEmail = 'admin.puja@elektronik.test';

  static const Set<String> adminEmails = <String>{
    adminEmail,
  };

  static bool isPujaAdminEmail(String? email) {
    if (email == null) return false;
    final normalized = email.trim().toLowerCase();
    return normalized.isNotEmpty && adminEmails.contains(normalized);
  }
}
