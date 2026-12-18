/// Pengguna yang sedang login.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
  });

  final String id;
  final String name; // nama tampilan
  final String username; // dipakai untuk login (huruf kecil)

  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
}
