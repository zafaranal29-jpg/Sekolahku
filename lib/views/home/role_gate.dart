import 'package:flutter/material.dart';

import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/views/home/home_shell.dart';

/// Menentukan beranda berdasarkan role yang login (PRD §5).
///
/// Semua role memakai [HomeShell]; isi menu & hak akses diatur per role.
class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  static Widget shellFor(Role role) => const HomeShell();

  @override
  Widget build(BuildContext context) => shellFor(Session.role);
}
