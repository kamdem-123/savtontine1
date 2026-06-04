enum UserRole { admin, membre }

class AppUser {
  final String id;
  final String nom;
  final UserRole role;
  final String? photoPath;

  AppUser({required this.id, required this.nom, required this.role, this.photoPath});

  bool get isAdmin => role == UserRole.admin;
}