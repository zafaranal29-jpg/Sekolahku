import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/firebase_service.dart';

/// Fasad tipis untuk layar autentikasi.
class AuthService {
  static final AuthService i = AuthService._();
  AuthService._();

  Future<AppUser> login({required String email, required String password}) =>
      FirebaseService.i.login(email: email, password: password);

  /// Pendaftaran mandiri hanya untuk wali murid (PRD F12).
  Future<void> registerWali({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String nis,
    required String studentName,
    required String kelas,
  }) =>
      FirebaseService.i.registerWali(
        name: name,
        email: email,
        password: password,
        phone: phone,
        nis: nis,
        studentName: studentName,
        kelas: kelas,
      );

  Future<void> logout() => FirebaseService.i.logout();

  /// Label role untuk UI.
  static String label(Role r) => roleLabel(r);
}
