import 'role.dart';

/// Jabatan organisasi (PRD F15): ketua OSIS atau ketua ekskul.
class Jabatan {
  final String jenis; // 'osis' | 'ekskul'
  final String nama; // 'OSIS' | 'Basket' | ...
  final DateTime? sampai; // masa jabatan (opsional)

  const Jabatan(this.jenis, this.nama, {this.sampai});

  String get label => jenis == 'osis' ? 'Ketua OSIS' : 'Ketua $nama';

  bool get aktif => sampai == null || sampai!.isAfter(DateTime.now());

  Map<String, dynamic> toMap() => {
        'jenis': jenis,
        'nama': nama,
        if (sampai != null) 'sampai': sampai!.toIso8601String(),
      };

  static Jabatan? from(dynamic v) {
    if (v is! Map) return null;
    final jenis = (v['jenis'] as String?) ?? 'ekskul';
    final nama = (v['nama'] as String?) ?? '';
    if (nama.isEmpty) return null;
    return Jabatan(jenis, nama, sampai: parseTs(v['sampai']));
  }
}

/// Akun pengguna. Satu dokumen `users/{uid}` di Firestore.
class AppUser implements AppUserLike {
  final String uid;
  final String email;
  final String name;
  @override
  final Role role;
  final bool active;

  // Siswa
  @override
  final String? nis;
  @override
  final String? kelas;
  final Jabatan? jabatan;

  // Guru
  final String? nip;
  final List<String> mapel;
  @override
  final String? waliKelas; // kelas yang diwalikan tahun ajaran ini

  /// Kelas yang diajar (diatur admin). Menentukan kelas mana yang boleh
  /// diinput nilainya, diabsen, dan dibaca rekapnya.
  final List<String> kelasAjar;

  // Wali murid
  final String? phone;

  /// NIS anak yang terakhir dipilih wali murid (biar nggak reset tiap login).
  final String? lastChildNis;

  /// Foto profil (URL Supabase Storage). Kosong = pakai avatar inisial.
  final String? photoUrl;

  /// Preferensi notifikasi per kategori (mading, nilai, absen, pesanan).
  final Map<String, bool> notifPrefs;

  final String? info;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.active = false,
    this.nis,
    this.kelas,
    this.jabatan,
    this.nip,
    this.mapel = const [],
    this.waliKelas,
    this.kelasAjar = const [],
    this.phone,
    this.lastChildNis,
    this.photoUrl,
    this.notifPrefs = const {},
    this.info,
    this.createdAt,
  });

  bool get isWaliKelas => role == Role.guru && (waliKelas?.isNotEmpty ?? false);

  bool get isKetua => role == Role.siswa && jabatan != null && jabatan!.aktif;

  /// Baris sub-judul yang tampil di kartu pengguna.
  String get infoLine {
    if (role == Role.siswa) {
      final k = kelas ?? '-';
      return isKetua ? '$k · ${jabatan!.label}' : 'Kelas $k';
    }
    if (role == Role.guru) {
      if (isWaliKelas) return 'Wali kelas $waliKelas';
      return mapel.isEmpty ? 'Guru' : mapel.join(', ');
    }
    if (role == Role.wali) return 'Wali murid';
    if (role == Role.koperasi) return 'Petugas koperasi';
    return 'Administrator';
  }

  AppUser copyWith({
    String? name,
    String? info,
    bool? active,
    String? kelas,
    String? waliKelas,
    List<String>? mapel,
    List<String>? kelasAjar,
    Jabatan? jabatan,
    String? phone,
  }) =>
      AppUser(
        uid: uid,
        email: email,
        name: name ?? this.name,
        role: role,
        active: active ?? this.active,
        nis: nis,
        kelas: kelas ?? this.kelas,
        jabatan: jabatan ?? this.jabatan,
        nip: nip,
        mapel: mapel ?? this.mapel,
        waliKelas: waliKelas ?? this.waliKelas,
        kelasAjar: kelasAjar ?? this.kelasAjar,
        phone: phone ?? this.phone,
        lastChildNis: lastChildNis,
        photoUrl: photoUrl ?? this.photoUrl,
        notifPrefs: notifPrefs,
        info: info ?? this.info,
        createdAt: createdAt,
      );

  static AppUser fromDoc(String uid, Map<String, dynamic> d) {
    final role = roleFromName(d['role'] as String?) ?? Role.siswa;
    return AppUser(
      uid: uid,
      email: (d['email'] as String?) ?? '',
      name: (d['name'] as String?) ?? 'Pengguna',
      role: role,
      active: d['active'] == true,
      nis: d['nis'] as String?,
      kelas: d['kelas'] as String?,
      jabatan: Jabatan.from(d['jabatan']),
      nip: d['nip'] as String?,
      mapel: (d['mapel'] as List?)?.map((e) => '$e').toList() ?? const [],
      waliKelas: d['waliKelas'] as String?,
      kelasAjar:
          (d['kelasAjar'] as List?)?.map((e) => '$e').toList() ?? const [],
      phone: d['phone'] as String?,
      lastChildNis: d['lastChildNis'] as String?,
      photoUrl: d['photoUrl'] as String?,
      notifPrefs: <String, bool>{
        for (final e in (d['notifPrefs'] as Map?)?.entries ??
            const <MapEntry<String, dynamic>>[])
          if (e.value is bool) '${e.key}': e.value as bool,
      },
      info: d['info'] as String?,
      createdAt: parseTs(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'name': name,
        'role': role.name,
        'active': active,
        if (nis != null) 'nis': nis,
        if (kelas != null) 'kelas': kelas,
        if (nip != null) 'nip': nip,
        if (mapel.isNotEmpty) 'mapel': mapel,
        if (waliKelas != null) 'waliKelas': waliKelas,
        if (kelasAjar.isNotEmpty) 'kelasAjar': kelasAjar,
        if (jabatan != null) 'jabatan': jabatan!.toMap(),
        if (phone != null) 'phone': phone,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (notifPrefs.isNotEmpty) 'notifPrefs': notifPrefs,
        if (info != null) 'info': info,
      };
}
