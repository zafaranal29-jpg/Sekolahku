import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:sekolahku/core/koneksi.dart';
import 'package:sekolahku/core/aliran_awal.dart';
import 'package:sekolahku/core/stream_ulang.dart';
import 'package:sekolahku/core/validasi.dart';
import 'package:sekolahku/core/pesanan_stok.dart';
import 'package:sekolahku/firebase_options.dart';
import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/content.dart';
import 'package:sekolahku/models/koperasi.dart';
import 'package:sekolahku/models/layanan.dart';
import 'package:sekolahku/models/notif.dart';
import 'package:sekolahku/models/role.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/models/user.dart';
import 'package:sekolahku/services/storage_service.dart';

/// Satu-satunya pintu data aplikasi (Firebase Auth + Firestore + Storage).
///
/// Prinsip:
/// - Query hanya memakai filter *equality* (tanpa `orderBy`) supaya tidak
///   butuh composite index; pengurutan dilakukan di Dart.
/// - Semua tulis-menulis mencatat `ApprovalLog` untuk jejak audit (PRD §10).
class FirebaseService {
  static final FirebaseService i = FirebaseService._();
  FirebaseService._();

  bool _ready = false;
  bool get ready => _ready;

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get db => FirebaseFirestore.instance;
  FirebaseStorage get storage => FirebaseStorage.instance;

  String get uid => auth.currentUser?.uid ?? '';

  Future<void> init() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
    }
    if (kIsWeb) {
      // Di web, saluran streaming Firestore bisa macet di balik proxy/jaringan
      // sekolah (listener berhenti di ConnectionState.waiting). Auto-deteksi
      // long-polling membuat listener tetap jalan walau WebSocket diblokir.
      db.settings = const Settings(
        persistenceEnabled: false,
        webExperimentalAutoDetectLongPolling: true,
      );
    }
    _ready = true;
  }

  static const _tahunAjaran = '2025/2026';

  // =====================================================================
  // SATU STREAM PER KUNCI
  //
  // Layar memanggil `FirebaseService.i.xxx()` **di dalam `build()`**, jadi
  // setiap `build()` menghasilkan objek stream baru. `StreamBuilder` lalu
  // membatalkan langganan lama dan mengulang dari `ConnectionState.waiting`;
  // kalau layar membangun ulang lebih cepat daripada pembacaan Firestore
  // selesai (mis. denyut pemeriksaan koneksi tiap beberapa detik), data yang
  // sudah tiba selalu dibuang sebelum sempat tampil -> kartu beranda wali
  // macet di skeleton, atau (sejak penjaga 8 detik) tampil "Tautan anak gagal
  // dimuat" walaupun querynya sendiri sukses.
  //
  // Solusi: satu stream disimpan per kunci dan dipakai ulang antar `build()`.
  // Objeknya selalu dibungkus `aliranUlang` (siaran + nilai terakhir diputar
  // ulang) sehingga aman didengarkan berkali-kali walau sumber aslinya
  // sekali-pakai; sumbernya tetap ditutup saat tidak ada pendengar.
  // =====================================================================
  final Map<String, Object> _aliran = {};

  Stream<T> _tetap<T>(String kunci, Stream<T> Function() buat) =>
      (_aliran[kunci] ??= aliranUlang(buat)) as Stream<T>;

  /// Dipakai saat ganti akun/keluar: stream lama tidak boleh dipakai ulang.
  void lupakanAliran() => _aliran.clear();

  /// Emit data awal lewat `get()` dulu, lalu lanjutkan listener realtime.
  ///
  /// Di web, listener Firestore kadang tertahan di `ConnectionState.waiting`
  /// (jaringan sekolah/proxy yang memblokir streaming). Dengan membaca sekali
  /// di awal, daftar tetap tampil walau kanal realtime belum tersambung.
  /// Baca awal dulu, lalu ikuti pembaruan langsung (lihat core/aliran_awal.dart).
  Stream<T> _firstThenLive<T>(
    Future<T> Function() first,
    Stream<T> live, {
    Duration batasDiam = const Duration(seconds: 8),
  }) =>
      aliranAwal(
        baca: first,
        live: live,
        batasDiam: batasDiam,
        ketikaBacaGagal: (e) {
          // Baca awal gagal = server tak terjangkau; beri tahu lapisan UI.
          Koneksi.gagal();
          if (kDebugMode) debugPrint('baca awal gagal: $e');
        },
      );

  // =====================================================================
  // AUTH
  // =====================================================================

  /// Login: Firebase Auth → dokumen `users/{uid}` → cek `active`.
  Future<AppUser> login(
      {required String email, required String password}) async {
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final u = cred.user!;
    final doc = await db.collection('users').doc(u.uid).get();
    if (!doc.exists) {
      await auth.signOut();
      throw Exception(
          'Data pengguna tidak ditemukan. Hubungi admin sekolah untuk melengkapi akun.');
    }
    final user = AppUser.fromDoc(u.uid, doc.data()!);
    if (!user.active) {
      await auth.signOut();
      throw Exception(
          'Akun Anda belum disetujui. Hubungi wali kelas atau admin sekolah.');
    }
    Session.user = user;
    lupakanAliran(); // hindari stream milik akun sebelumnya
    return user;
  }

  Future<void> logout() async {
    await auth.signOut();
    Session.clear();
    lupakanAliran();
  }

  /// Registrasi mandiri HANYA untuk wali murid (PRD F12).
  /// Akun dibuat nonaktif dan menunggu persetujuan wali kelas.
  Future<void> registerWali({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String nis,
    required String studentName,
    required String kelas,
  }) async {
    final galatEmail = salahEmail(email);
    if (galatEmail != null) throw Exception(galatEmail);

    final cred = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final u = cred.user!;
    await db.collection('users').doc(u.uid).set({
      'uid': u.uid,
      'email': email.trim(),
      'name': name.trim(),
      'role': Role.wali.name,
      'active': false,
      'phone': phone.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    });
    // Pengajuan tautan anak ikut dibuat (menunggu persetujuan wali kelas).
    // ID dokumen `<nis>__<uid>` supaya ayah & ibu bisa tertaut ke anak yang
    // sama tanpa saling menimpa.
    await db.collection('parent_links').doc('${nis.trim()}__${u.uid}').set({
      'studentId': nis.trim(),
      'studentName': studentName.trim(),
      'kelas': kelas,
      'parentUid': u.uid,
      'parentName': name.trim(),
      'waliKelasUid': await _waliKelasUidFor(kelas),
      'status': 'Menunggu',
      'createdAt': DateTime.now().toIso8601String(),
    });
    await auth.signOut();
  }

  /// Admin membuat akun role apa pun kecuali wali murid (PRD F12).
  ///
  /// Memakai instance Firebase kedua supaya sesi admin yang sedang login
  /// tidak tergeser oleh `createUserWithEmailAndPassword`.
  Future<AppUser> createAccount({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? nis,
    String? kelas,
    String? nip,
    List<String> mapel = const [],
    List<String> kelasAjar = const [],
    String? waliKelas,
    String? phone,
  }) async {
    // Aturan akun SekolahKu: semua akun memakai email sekolah. Ditegakkan di
    // lapisan data supaya pemanggil mana pun (admin, seed, skrip) tetap aman.
    final galatEmail = salahEmail(email);
    if (galatEmail != null) throw Exception(galatEmail);

    FirebaseApp app;
    try {
      app = Firebase.app('provisioning');
    } on FirebaseException {
      app = await Firebase.initializeApp(
        name: 'provisioning',
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final secondary = FirebaseAuth.instanceFor(app: app);
    final cred = await secondary.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final newUid = cred.user!.uid;
    await secondary.signOut();

    final user = AppUser(
      uid: newUid,
      email: email.trim(),
      name: name.trim(),
      role: role,
      active: true,
      nis: role == Role.siswa ? nis : null,
      kelas: role == Role.siswa ? kelas : null,
      nip: role == Role.guru ? nip : null,
      mapel: role == Role.guru ? mapel : const [],
      kelasAjar: role == Role.guru ? kelasAjar : const [],
      waliKelas: role == Role.guru ? waliKelas : null,
      phone: phone,
      info: roleLabel(role),
      createdAt: DateTime.now(),
    );

    await db.collection('users').doc(newUid).set({
      ...user.toMap(),
      'createdAt': DateTime.now().toIso8601String(),
    });

    if (role == Role.siswa && nis != null && nis.isNotEmpty) {
      await db.collection('students').doc(nis).set({
        'name': name.trim(),
        'kelas': kelas ?? '',
        'uid': newUid,
        'tahunAjaran': _tahunAjaran,
      }, SetOptions(merge: true));
    }
    if (role == Role.guru && waliKelas != null && waliKelas.isNotEmpty) {
      await db.collection('classes').doc(waliKelas).set({
        'nama': waliKelas,
        'waliKelasUid': newUid,
        'waliKelasName': name.trim(),
        'tahunAjaran': _tahunAjaran,
      }, SetOptions(merge: true));
    }
    await log(
      type: 'akun',
      targetId: newUid,
      targetName: name.trim(),
      decision: 'Disetujui',
      reason: 'Dibuat admin',
    );
    return user;
  }

  /// Bootstrap admin pertama (idempoten) + perbaikan mandiri kalau dokumen
  /// admin ada tapi `active` masih false.
  /// Pembuatan akun admin pertama. Kredensial WAJIB datang dari luar
  /// (--dart-define), tidak pernah ditulis di kode: dulu password default
  /// ikut ter-compile ke bundle web sehingga bisa dibaca siapa pun.
  Future<bool> bootstrapAdmin({
    required String email,
    required String password,
  }) async {
    // Jangan pernah menyentuh sesi kalau sudah ada yang login.
    if (!_ready || auth.currentUser != null) return false;
    try {
      final cred = await auth.createUserWithEmailAndPassword(
          email: email, password: password);
      final u = cred.user!;
      await db.collection('users').doc(u.uid).set({
        'uid': u.uid,
        'email': email,
        'name': 'Admin Sekolah',
        'role': Role.admin.name,
        'active': true,
        'info': 'Administrator',
        'createdAt': DateTime.now().toIso8601String(),
      });
      await auth.signOut();
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;
      // Sudah ada: coba pulihkan bila dokumennya hilang / nonaktif.
      try {
        final cred = await auth.signInWithEmailAndPassword(
            email: email, password: password);
        final u = cred.user!;
        final ref = db.collection('users').doc(u.uid);
        final doc = await ref.get();
        if (!doc.exists) {
          await ref.set({
            'uid': u.uid,
            'email': email,
            'name': 'Admin Sekolah',
            'role': Role.admin.name,
            'active': true,
            'info': 'Administrator',
            'createdAt': DateTime.now().toIso8601String(),
          });
        }
        await auth.signOut();
      } catch (e) {
        if (kDebugMode) debugPrint('bootstrap repair dilewati: $e');
      }
      return false;
    }
  }

  // =====================================================================
  // USERS
  // =====================================================================

  Stream<List<AppUser>> usersStream() =>
      _tetap('usersStream:', () => _rawusersStream());

  Stream<List<AppUser>> _rawusersStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('users').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => AppUser.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  /// Profil pengguna yang sedang masuk, dibaca dari dokumennya sendiri.
  ///
  /// `usersStream()` membaca SELURUH koleksi `users`, dan aturan Firestore
  /// hanya mengizinkan itu untuk admin/guru. Halaman Profil dipakai semua
  /// peran, jadi memakai `usersStream()` di sana membuat siswa menerima
  /// `permission-denied` dan melihat layar galat.
  Stream<AppUser?> meStream(String uid) =>
      _tetap('meStream:$uid', () => _rawmeStream(uid));

  Stream<AppUser?> _rawmeStream(String uid) {
    if (!_ready || uid.isEmpty) return Stream<AppUser?>.value(null);
    return db.collection('users').doc(uid).snapshots().tapKoneksi().map((d) =>
        d.exists && d.data() != null ? AppUser.fromDoc(d.id, d.data()!) : null);
  }

  Future<AppUser?> userOnce(String uid) async {
    final doc = await db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc.id, doc.data()!);
  }

  Future<void> setUserActive({required String uid, required bool active}) =>
      db.collection('users').doc(uid).update({'active': active});

  /// Admin menetapkan kelas yang diajar seorang guru.
  /// Kelas kosong = guru tidak boleh menginput nilai/absen sama sekali.
  Future<void> setKelasAjar({
    required String uid,
    required List<String> kelasAjar,
  }) =>
      db.collection('users').doc(uid).update({'kelasAjar': kelasAjar});

  Future<void> updateProfile({
    required String uid,
    String? name,
    String? phone,
    String? photoUrl,
  }) =>
      db.collection('users').doc(uid).update({
        if (name != null && name.isNotEmpty) 'name': name,
        if (phone != null) 'phone': phone,
        if (photoUrl != null) 'photoUrl': photoUrl,
      });

  /// Simpan preferensi notifikasi per kategori (merge, jadi tidak menimpa
  /// kategori lain).
  Future<void> setNotifPref(String key, bool value) async {
    final uid = Session.uid;
    if (uid == null) return;
    final ref = db.collection('users').doc(uid);
    // `set(merge: true)` menggabung FIELD tingkat atas, bukan isi peta di
    // dalamnya: mengirim {notifPrefs: {satu kunci}} akan MENGHAPUS preferensi
    // lain. Jadi peta lama dibaca dulu, baru ditimpa satu kunci.
    final lama = (await ref.get()).data()?['notifPrefs'];
    final peta = <String, dynamic>{
      if (lama is Map) ...Map<String, dynamic>.from(lama),
      key: value,
    };
    await ref.set({'notifPrefs': peta}, SetOptions(merge: true));
  }

  /// Ganti kata sandi: verifikasi sandi lama dulu (re-authenticate), baru ganti.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final u = auth.currentUser;
    if (u == null || u.email == null) {
      throw Exception('Sesi login tidak ditemukan, coba masuk ulang.');
    }
    final cred = EmailAuthProvider.credential(
        email: u.email!, password: currentPassword);
    await u.reauthenticateWithCredential(cred);
    await u.updatePassword(newPassword);
  }

  /// Kirim tautan reset kata sandi ke email akun (jalur cadangan).
  Future<void> sendResetEmail(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());

  /// Catat permintaan reset di antrean admin. Dipanggil dari layar Masuk yang
  /// belum punya sesi — rules mengizinkan tulis tanpa login untuk koleksi ini.
  Future<void> mintaResetSandi(String email) async {
    await db.collection('reset_requests').doc().set({
      'email': email.trim(),
      'status': 'Menunggu',
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  /// Antrean permintaan reset untuk panel admin.
  Stream<List<({String id, String email, DateTime at, String status})>>
      resetRequestsStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('reset_requests').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) {
        final m = d.data();
        return (
          id: d.id,
          email: (m['email'] as String?) ?? '',
          at: parseTs(m['createdAt']) ?? DateTime.now(),
          status: (m['status'] as String?) ?? 'Menunggu',
        );
      }).toList()
        ..sort((a, b) => b.at.compareTo(a.at));
      return list;
    });
  }

  /// Admin menandai permintaan sudah ditangani.
  Future<void> selesaikanReset(String id) async {
    await db.collection('reset_requests').doc(id).update({
      'status': 'Selesai',
      'handledBy': Session.name,
      'at': DateTime.now().toIso8601String(),
    });
  }

  /// Admin mengganti kata sandi akun lain. Firebase melarang klien mengganti
  /// sandi user lain, jadi jalurnya lewat endpoint server `api/ganti-sandi.js`
  /// (Admin SDK). Tanpa `FIREBASE_SERVICE_ACCOUNT` di Vercel, endpoint 503.
  Future<void> adminGantiSandi({
    required String email,
    required String password,
  }) async {
    if (!kIsWeb) {
      throw Exception('Fitur ini hanya tersedia di aplikasi web.');
    }
    final token = await auth.currentUser?.getIdToken();
    if (token == null) throw Exception('Sesi admin tidak ditemukan.');
    final r = await http.post(
      Uri.parse('${Uri.base.origin}/api/ganti-sandi'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (r.statusCode == 200) return;
    var pesan = 'Gagal mengganti kata sandi.';
    try {
      pesan = (jsonDecode(r.body)['error'] as String?) ?? pesan;
    } catch (_) {}
    throw Exception(pesan);
  }

  /// Admin menetapkan / mencabut jabatan ketua organisasi (PRD F15).
  Future<void> setJabatan({
    required String uid,
    required String studentName,
    Jabatan? jabatan,
  }) async {
    await db.collection('users').doc(uid).update({
      'jabatan': jabatan == null ? FieldValue.delete() : jabatan.toMap(),
    });
    await log(
      type: 'ketua',
      targetId: uid,
      targetName: studentName,
      decision: jabatan == null ? 'Ditolak' : 'Disetujui',
      reason:
          jabatan == null ? 'Dicabut' : 'Ditetapkan sebagai ${jabatan.label}',
    );
  }

  Future<void> setWaliKelas({
    required String guruUid,
    required String guruName,
    String? kelas,
  }) async {
    await db.collection('users').doc(guruUid).update({
      'waliKelas': kelas ?? FieldValue.delete(),
    });
    if (kelas != null && kelas.isNotEmpty) {
      await db.collection('classes').doc(kelas).set({
        'nama': kelas,
        'waliKelasUid': guruUid,
        'waliKelasName': guruName,
        'tahunAjaran': _tahunAjaran,
      }, SetOptions(merge: true));
    }
  }

  // =====================================================================
  // KELAS & SISWA
  // =====================================================================

  Stream<List<SchoolClass>> classesStream() =>
      _tetap('classesStream:', () => _rawclassesStream());

  Stream<List<SchoolClass>> _rawclassesStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('classes').snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => SchoolClass.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => a.nama.compareTo(b.nama));
      return list;
    });
  }

  Future<void> upsertClass(SchoolClass c) =>
      db.collection('classes').doc(c.nama).set(c.toMap());

  Stream<List<Student>> studentsStream() =>
      _tetap('studentsStream:', () => _rawstudentsStream());

  Stream<List<Student>> _rawstudentsStream() {
    if (!_ready) return Stream.value(const []);
    final scope = _kelasScope();
    if (scope != null) {
      // Guru: hanya siswa di kelas yang diajar. Ikut membatasi dropdown kelas
      // di form nilai/absen/catatan tanpa perlu logika tambahan di layar.
      return _mergedByKelas<Student>(
        collection: 'students',
        kelas: scope,
        fromDoc: Student.fromDoc,
        compare: (a, b) => a.name.compareTo(b.name),
      );
    }
    return db.collection('students').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => Student.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  /// `null` = tidak dibatasi (admin). Selain admin dibatasi ke kelas ajar.
  List<String>? _kelasScope() {
    if (Session.isAdmin) return null;
    return Session.user?.kelasAjar ?? const <String>[];
  }

  /// Menggabungkan beberapa query `kelas == k` menjadi satu stream.
  ///
  /// Query tanpa filter kelas akan ditolak rules (`kelas in kelasAjar`),
  /// jadi guru membaca per kelas lalu digabung di sini.
  Stream<List<T>> _mergedByKelas<T>({
    required String collection,
    required List<String> kelas,
    required T Function(String id, Map<String, dynamic> data) fromDoc,
    required int Function(T a, T b) compare,
  }) {
    if (kelas.isEmpty) return Stream<List<T>>.value(const []);
    final perKelas = <String, Map<String, T>>{};
    final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    late final StreamController<List<T>> ctrl;

    void emit() {
      final all = <T>[for (final m in perKelas.values) ...m.values]
        ..sort(compare);
      if (!ctrl.isClosed) ctrl.add(all);
    }

    void subscribe(String k) {
      perKelas[k] = <String, T>{};
      subs.add(db
          .collection(collection)
          .where('kelas', isEqualTo: k)
          .snapshots()
          .tapKoneksi()
          .listen(
        (s) {
          perKelas[k] = {
            for (final d in s.docs) d.id: fromDoc(d.id, d.data()),
          };
          emit();
        },
        onError: (Object e, StackTrace st) {
          if (!ctrl.isClosed) ctrl.addError(e, st);
        },
      ));
    }

    ctrl = StreamController<List<T>>(
      onListen: () => kelas.forEach(subscribe),
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  Future<void> upsertStudent(Student s) => db
      .collection('students')
      .doc(s.nis)
      .set(s.toMap(), SetOptions(merge: true));

  Future<void> deleteStudent(String nis) =>
      db.collection('students').doc(nis).delete();

  // =====================================================================
  // TAUTAN WALI MURID ↔ SISWA
  // =====================================================================

  Stream<List<ParentLink>> linksForParent(String parentUid) =>
      _tetap('linksForParent:$parentUid', () => _rawlinksForParent(parentUid));

  Stream<List<ParentLink>> _rawlinksForParent(String parentUid) {
    if (!_ready || parentUid.isEmpty) return Stream.value(const []);
    final q =
        db.collection('parent_links').where('parentUid', isEqualTo: parentUid);
    List<ParentLink> petakan(QuerySnapshot<Map<String, dynamic>> s) =>
        s.docs.map((d) => ParentLink.fromDoc(d.id, d.data())).toList();
    // Wajib lewat baca awal: kalau hanya mengandalkan listener, kartu anak di
    // beranda wali bisa diam di skeleton selamanya (lihat _firstThenLive).
    return _firstThenLive(
      () async => petakan(await q.get()),
      q.snapshots().tapKoneksi().map(petakan),
    );
  }

  Stream<List<ParentLink>> linksStream({String? waliKelasUid}) => _tetap(
      'linksStream:${waliKelasUid ?? "*"}',
      () => _rawlinksStream(waliKelasUid: waliKelasUid));

  Stream<List<ParentLink>> _rawlinksStream({String? waliKelasUid}) {
    if (!_ready) return Stream.value(const []);
    final q = waliKelasUid == null
        ? db.collection('parent_links')
        : db
            .collection('parent_links')
            .where('waliKelasUid', isEqualTo: waliKelasUid);
    List<ParentLink> petakan(QuerySnapshot<Map<String, dynamic>> s) =>
        s.docs.map((d) => ParentLink.fromDoc(d.id, d.data())).toList()
          ..sort((a, b) => a.studentName.compareTo(b.studentName));
    return _firstThenLive(
      () async => petakan(await q.get()),
      q.snapshots().tapKoneksi().map(petakan),
    );
  }

  /// Wali murid mengajukan tautan anak (PRD F13).
  ///
  /// Kalau tautan untuk anak ini sudah disetujui, pengajuan ditolak supaya
  /// status yang sudah beres tidak ke-reset jadi "Menunggu".
  Future<void> requestLink({
    required String nis,
    required String studentName,
    required String kelas,
  }) async {
    final u = Session.user!;
    final id = '${nis.trim()}__${u.uid}';
    final existing = await db.collection('parent_links').doc(id).get();
    if (existing.data()?['status'] == 'Disetujui') {
      throw Exception('Tautan $studentName sudah disetujui.');
    }
    await db.collection('parent_links').doc(id).set({
      'studentId': nis.trim(),
      'studentName': studentName.trim(),
      'kelas': kelas,
      'parentUid': u.uid,
      'parentName': u.name,
      'waliKelasUid': await _waliKelasUidFor(kelas),
      'status': 'Menunggu',
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  /// Simpan NIS anak yang terakhir dipilih wali (dipakai saat login berikutnya).
  Future<void> setLastChild(String nis) async {
    final uid = Session.uid;
    if (uid == null) return;
    await db
        .collection('users')
        .doc(uid)
        .set({'lastChildNis': nis}, SetOptions(merge: true));
  }

  Future<void> decideLink({
    required ParentLink link,
    required bool approve,
    String? reason,
  }) async {
    await db.collection('parent_links').doc(link.docId).update({
      'status': approve ? 'Disetujui' : 'Ditolak',
      if (reason != null) 'reason': reason,
    });
    if (approve) {
      // Aktifkan akun wali murid yang bersangkutan.
      await setUserActive(uid: link.parentUid, active: true);
      // Simpan daftar wali ke dokumen siswa supaya penulisan nilai/absen
      // berikutnya otomatis membawa parentUids (dipakai rules).
      await db.collection('students').doc(link.nis).set({
        'parentUids': FieldValue.arrayUnion([link.parentUid]),
      }, SetOptions(merge: true));
      await _backfillParent(link.nis, link.parentUid);
      await notify(
        title: 'Tautan anak disetujui',
        sub: '${link.studentName} (${link.kelas}) kini tertaut ke akun Anda.',
        emoji: '🔗',
        type: 'tautan',
        toUid: link.parentUid,
      );
    } else {
      await notify(
        title: 'Tautan anak ditolak',
        sub: reason ?? 'Pengajuan tautan ${link.studentName} ditolak.',
        emoji: '⚠️',
        type: 'tautan',
        toUid: link.parentUid,
      );
    }
    await log(
      type: 'tautan',
      targetId: link.nis,
      targetName: '${link.parentName} → ${link.studentName}',
      decision: approve ? 'Disetujui' : 'Ditolak',
      reason: reason,
    );
  }

  /// Persetujuan akun wali murid (PRD F12).
  Future<void> decideAccount({
    required AppUser user,
    required bool approve,
    String? reason,
  }) async {
    await setUserActive(uid: user.uid, active: approve);
    await notify(
      title: approve ? 'Akun disetujui' : 'Akun ditolak',
      sub: approve
          ? 'Akun Anda sudah aktif. Selamat datang di SekolahKu.'
          : (reason ?? 'Pendaftaran akun ditolak wali kelas.'),
      emoji: approve ? '✅' : '⚠️',
      type: 'akun',
      toUid: user.uid,
    );
    await log(
      type: 'akun',
      targetId: user.uid,
      targetName: user.name,
      decision: approve ? 'Disetujui' : 'Ditolak',
      reason: reason,
    );
  }

  // =====================================================================
  // NILAI · ABSEN · CATATAN GURU
  // =====================================================================

  /// Query akademik yang aman terhadap rules:
  /// - siswa  → `studentUid == uid`
  /// - wali   → `parentUids` array-contains uid
  /// - guru/admin → filter `nis` (boleh baca semua)
  Query<Map<String, dynamic>> _academicQuery(String collection, String nis) {
    final col = db.collection(collection);
    if (Session.isWali) {
      return col.where('parentUids', arrayContains: uid);
    }
    if (Session.isSiswa) {
      return col.where('studentUid', isEqualTo: uid);
    }
    return col.where('nis', isEqualTo: nis);
  }

  Stream<List<Grade>> gradesFor(String nis) =>
      _tetap('gradesFor:$nis', () => _rawgradesFor(nis));

  Stream<List<Grade>> _rawgradesFor(String nis) {
    if (!_ready) return Stream.value(const []);
    return _academicQuery('grades', nis).snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => Grade.fromDoc(d.id, d.data()))
          .where((g) => Session.isWali ? g.nis == nis : true)
          .toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
      return list;
    });
  }

  Stream<List<Grade>> allGrades() =>
      _tetap('allGrades:', () => _rawallGrades());

  Stream<List<Grade>> _rawallGrades() {
    if (!_ready) return Stream.value(const []);
    final scope = _kelasScope();
    if (scope != null) {
      return _mergedByKelas<Grade>(
        collection: 'grades',
        kelas: scope,
        fromDoc: Grade.fromDoc,
        compare: (a, b) => b.tanggal.compareTo(a.tanggal),
      );
    }
    return db.collection('grades').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => Grade.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
      return list;
    });
  }

  Future<void> addGrade(Grade g) async {
    final ref = db.collection('grades').doc();
    await ref.set({
      ...g.toMap(),
      'studentUid': await _studentUid(g.nis),
      'parentUids': await _parentUids(g.nis),
    });
    await notify(
      title: 'Nilai baru: ${g.mapel}',
      sub: '${g.jenis} · ${g.nilai.toStringAsFixed(0)} untuk ${g.nis}',
      emoji: '📊',
      type: 'nilai',
      toUid: await _studentUid(g.nis),
      toKelas: g.kelas,
    );
  }

  Future<void> deleteGrade(String id) =>
      db.collection('grades').doc(id).delete();

  /// Simpan satu komponen nilai dari tabel input guru. Id dokumen tetap per
  /// NIS+mapel+komponen, jadi satu komponen cuma punya satu nilai (yang lama
  /// ditimpa, bukan ditambah baris baru).
  ///
  /// Sengaja tanpa `get()` dulu: membaca dokumen yang belum ada ditolak rules
  /// (resource.data kosong), dulu bikin simpan gagal diam-diam.
  Future<void> simpanSatuNilai({
    required String nis,
    required String kelas,
    required String mapel,
    required String jenis,
    required double nilai,
    double? nilaiLama,
    String? idLama,
  }) async {
    final guru = Session.user!;
    final ref = db
        .collection('grades')
        .doc(idLama ?? '$nis-${_slug(mapel)}-${_slug(jenis)}');
    final uid = await _studentUid(nis);
    await ref.set({
      'nis': nis,
      'kelas': kelas,
      'mapel': mapel,
      'jenis': jenis,
      'nilai': nilai,
      'tanggal': DateTime.now().toIso8601String(),
      'guruUid': guru.uid,
      'guruName': guru.name,
      'tahunAjaran': '2025/2026',
      'studentUid': uid,
      'parentUids': await _parentUids(nis),
    });
    if (nilaiLama == nilai) return; // nilai tidak berubah, tanpa notifikasi
    try {
      await notify(
        title: 'Nilai baru: $mapel',
        sub: '$jenis · ${angkaNilai(nilai)} untuk $nis',
        emoji: '📊',
        type: 'nilai',
        toUid: uid,
        toKelas: kelas,
      );
    } catch (_) {
      // Notifikasi bersifat best-effort; nilainya sudah tersimpan.
    }
  }

  Stream<List<Attendance>> attendanceFor(String nis) =>
      _tetap('attendanceFor:$nis', () => _rawattendanceFor(nis));

  Stream<List<Attendance>> _rawattendanceFor(String nis) {
    if (!_ready) return Stream.value(const []);
    return _academicQuery('attendance', nis).snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => Attendance.fromDoc(d.id, d.data()))
          .where((a) => Session.isWali ? a.nis == nis : true)
          .toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
      return list;
    });
  }

  Stream<List<Attendance>> allAttendance() =>
      _tetap('allAttendance:', () => _rawallAttendance());

  Stream<List<Attendance>> _rawallAttendance() {
    if (!_ready) return Stream.value(const []);
    final scope = _kelasScope();
    if (scope != null) {
      return _mergedByKelas<Attendance>(
        collection: 'attendance',
        kelas: scope,
        fromDoc: Attendance.fromDoc,
        compare: (a, b) => b.tanggal.compareTo(a.tanggal),
      );
    }
    return db.collection('attendance').snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => Attendance.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
      return list;
    });
  }

  /// Ubah status absen satu siswa untuk satu pertemuan — dipakai tabel
  /// absensi guru yang menyimpan setiap kali satu sel dipilih.
  Future<void> simpanSatuAbsen({
    required String nis,
    required String kelas,
    required String mapel,
    required int pertemuan,
    required String status,
    required DateTime tanggal,
    String? idLama,
  }) async {
    final guru = Session.user!;
    final ref = db.collection('attendance').doc(idLama ??
        '$nis-${_dayKey(tanggal)}-$pertemuan-${_slug(mapel)}');
    await ref.set({
      'nis': nis,
      'kelas': kelas,
      'mapel': mapel,
      'tanggal': tanggal.toIso8601String(),
      'status': status,
      'pertemuan': pertemuan,
      'guruUid': guru.uid,
      'guruName': guru.name,
      'studentUid': await _studentUid(nis),
      'parentUids': await _parentUids(nis),
    });
  }

  /// Simpan absen satu pertemuan untuk banyak siswa sekaligus.
  Future<void> saveAttendance({
    required String kelas,
    required String mapel,
    required DateTime tanggal,
    required int pertemuan,
    required Map<String, String> statusByNis, // nis → status
    required Map<String, String> nameByNis,
  }) async {
    final guru = Session.user!;
    final batch = db.batch();
    for (final entry in statusByNis.entries) {
      final nis = entry.key;
      // ID menyertakan mapel: dua guru berbeda di kelas yang sama bisa
      // mengabsen di tanggal & pertemuan yang sama tanpa saling menimpa.
      final ref = db
          .collection('attendance')
          .doc('$nis-${_dayKey(tanggal)}-$pertemuan-${_slug(mapel)}');
      batch.set(ref, {
        'nis': nis,
        'kelas': kelas,
        'mapel': mapel,
        'tanggal': tanggal.toIso8601String(),
        'status': entry.value,
        'pertemuan': pertemuan,
        'guruUid': guru.uid,
        'guruName': guru.name,
        'studentUid': await _studentUid(nis),
        'parentUids': await _parentUids(nis),
      });
    }
    await batch.commit();
    await notify(
      title: 'Absensi diperbarui',
      sub: '$mapel · $kelas · pertemuan $pertemuan',
      emoji: '🗓️',
      type: 'absen',
      toKelas: kelas,
    );
  }

  Future<void> deleteAttendance(String id) =>
      db.collection('attendance').doc(id).delete();

  Stream<List<TeacherNote>> notesFor(String nis, {bool onlyVisible = false}) =>
      _tetap('notesFor:$nis|$onlyVisible',
          () => _rawnotesFor(nis, onlyVisible: onlyVisible));

  Stream<List<TeacherNote>> _rawnotesFor(String nis,
      {bool onlyVisible = false}) {
    if (!_ready) return Stream.value(const []);
    Query<Map<String, dynamic>> q = _academicQuery('teacher_notes', nis);
    // Filter visibilitas ikut di query (bukan hanya di UI) supaya rules bisa
    // memverifikasi bahwa siswa/wali hanya menerima catatan 'terlihat'.
    if (onlyVisible && (Session.isSiswa || Session.isWali)) {
      q = q.where('visibility', isEqualTo: 'terlihat');
    }
    return q.snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => TeacherNote.fromDoc(d.id, d.data()))
          .where((n) => Session.isWali ? n.nis == nis : true)
          .where((n) => onlyVisible ? n.terlihat : true)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<TeacherNote>> allNotes() =>
      _tetap('allNotes:', () => _rawallNotes());

  Stream<List<TeacherNote>> _rawallNotes() {
    if (!_ready) return Stream.value(const []);
    final scope = _kelasScope();
    if (scope != null) {
      return _mergedByKelas<TeacherNote>(
        collection: 'teacher_notes',
        kelas: scope,
        fromDoc: TeacherNote.fromDoc,
        compare: (a, b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    return db.collection('teacher_notes').snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => TeacherNote.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addNote(TeacherNote n) async {
    await db.collection('teacher_notes').doc().set({
      ...n.toMap(),
      'studentUid': await _studentUid(n.nis),
      'parentUids': await _parentUids(n.nis),
    });
    if (n.terlihat) {
      await notify(
        title: 'Catatan guru baru',
        sub: '${n.guruName}: ${n.text}',
        emoji: '📝',
        type: 'catatan',
        toUid: await _studentUid(n.nis),
        toKelas: n.kelas,
      );
    }
  }

  Future<void> deleteNote(String id) =>
      db.collection('teacher_notes').doc(id).delete();

  // =====================================================================
  // MADING & AGENDA
  // =====================================================================

  Stream<List<Mading>> madingsStream() =>
      _tetap('madingsStream:', () => _rawmadingsStream());

  Stream<List<Mading>> _rawmadingsStream() {
    if (!_ready) return Stream.value(const []);
    // Dibungkus aliranUlang: elemen daftar bisa dibuang & dibangun lagi saat
    // digulir, dan stream Firestore sekali pakai (lihat core/stream_ulang.dart).
    return _firstThenLive(
      () async => _mapMadings(await db.collection('madings').get()),
      db.collection('madings').snapshots().tapKoneksi().map(_mapMadings),
    );
  }

  List<Mading> _mapMadings(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Mading.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          return b.createdAt.compareTo(a.createdAt);
        });

  Future<void> createMading(Mading m) async {
    final ref = db.collection('madings').doc();
    await ref.set(m.toMap());
    if (m.terbit) {
      await notify(
        title: 'Pengumuman baru',
        sub: m.title,
        emoji: '📣',
        type: 'mading',
        toKelas: m.targetType == 'Kelas' ? m.targetValue : null,
        toRole: m.targetType == 'Role' ? m.targetValue : null,
      );
    }
  }

  Future<void> decideMading({
    required Mading m,
    required bool approve,
    String? reason,
  }) async {
    await db.collection('madings').doc(m.id).update({
      'status': approve ? 'Terbit' : 'Ditolak',
      if (reason != null) 'rejectReason': reason,
      if (approve) 'publishedAt': DateTime.now().toIso8601String(),
    });
    await notify(
      title: approve ? 'Posting Anda terbit' : 'Posting Anda ditolak',
      sub: approve
          ? m.title
          : '${m.title} — ${reason ?? 'tidak sesuai ketentuan'}',
      emoji: approve ? '📣' : '⚠️',
      type: 'mading',
      toUid: m.ownerUid,
    );
    await log(
      type: 'mading',
      targetId: m.id,
      targetName: m.title,
      decision: approve ? 'Disetujui' : 'Ditolak',
      reason: reason,
    );
  }

  Future<void> setMadingPinned(String id, bool pinned) =>
      db.collection('madings').doc(id).update({'pinned': pinned});

  Future<void> deleteMading(String id) =>
      db.collection('madings').doc(id).delete();

  Stream<List<AgendaEvent>> agendasStream() =>
      _tetap('agendasStream:', () => _rawagendasStream());

  Stream<List<AgendaEvent>> _rawagendasStream() {
    if (!_ready) return Stream.value(const []);
    // Kalender punya dua StreamBuilder di satu halaman; tanpa pembungkus ini
    // gulir jauh lalu balik membuat halaman jadi kotak galat abu-abu.
    return _firstThenLive(
      () async => _mapAgendas(await db.collection('agendas').get()),
      db.collection('agendas').snapshots().tapKoneksi().map(_mapAgendas),
    );
  }

  /// Data awal pernah ter-seed dua kali sehingga ada dua dokumen agenda dengan
  /// judul & tanggal sama. Dedup di sini supaya daftar agenda tidak menampilkan
  /// kartu kembar (dokumen pertama yang dipakai).
  List<AgendaEvent> _mapAgendas(QuerySnapshot<Map<String, dynamic>> s) {
    final seen = <String>{};
    final list = <AgendaEvent>[];
    for (final d in s.docs) {
      final a = AgendaEvent.fromDoc(d.id, d.data());
      // Detik diabaikan: seed ganda bisa membuat jamnya beda beberapa detik.
      final j = a.date;
      final kunci = '${a.title}|${j.year}-${j.month}-${j.day} '
          '${j.hour}:${j.minute}|${a.kelas ?? ''}';
      if (!seen.add(kunci)) continue;
      list.add(a);
    }
    return list..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<void> addAgenda(AgendaEvent a) =>
      db.collection('agendas').doc().set(a.toMap());

  Future<void> deleteAgenda(String id) =>
      db.collection('agendas').doc(id).delete();

  // =====================================================================
  // PENGADUAN FASILITAS
  // =====================================================================

  Stream<List<Complaint>> complaintsStream({String? mineUid}) => _tetap(
      'complaintsStream:${mineUid ?? "*"}',
      () => _rawcomplaintsStream(mineUid: mineUid));

  Stream<List<Complaint>> _rawcomplaintsStream({String? mineUid}) {
    if (!_ready) return Stream.value(const []);
    final q = mineUid == null
        ? db.collection('complaints')
        : db.collection('complaints').where('ownerUid', isEqualTo: mineUid);
    return q.snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => Complaint.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createComplaint(Complaint c) async {
    await db.collection('complaints').doc().set(c.toMap());
  }

  Future<void> updateComplaint({
    required Complaint c,
    required String status,
    String? note,
    String? rejectReason,
  }) async {
    await db.collection('complaints').doc(c.id).update({
      'status': status,
      if (note != null) 'note': note,
      if (rejectReason != null) 'rejectReason': rejectReason,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    await notify(
      title: 'Status pengaduan: $status',
      sub: '${c.loc} — ${note ?? c.desc}',
      emoji: '🛠️',
      type: 'pengaduan',
      toUid: c.ownerUid,
    );
  }

  // =====================================================================
  // LAPOR & ASPIRASI
  // =====================================================================

  Stream<List<Aspiration>> aspirationsStream(
          {String? mineUid, String? waliKelasUid}) =>
      _tetap(
          'aspirationsStream:${mineUid ?? "*"}|${waliKelasUid ?? "*"}',
          () => _rawaspirationsStream(
              mineUid: mineUid, waliKelasUid: waliKelasUid));

  Stream<List<Aspiration>> _rawaspirationsStream(
      {String? mineUid, String? waliKelasUid}) {
    if (!_ready) return Stream.value(const []);
    Query<Map<String, dynamic>> q = db.collection('aspirations');
    if (mineUid != null) {
      q = q.where('ownerUid', isEqualTo: mineUid);
    } else if (waliKelasUid != null) {
      q = q.where('waliKelasUid', isEqualTo: waliKelasUid);
    }
    return q.snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => Aspiration.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createAspiration(Aspiration a) async {
    await db.collection('aspirations').doc().set({
      ...a.toMap(),
      'waliKelasUid': a.waliKelasUid.isNotEmpty
          ? a.waliKelasUid
          : await _waliKelasUidFor(a.kelas),
    });
  }

  Future<void> replyAspiration({
    required Aspiration a,
    required String reply,
    bool close = false,
  }) async {
    await db.collection('aspirations').doc(a.id).update({
      'reply': reply,
      'repliedBy': Session.name,
      'status': close ? 'Selesai' : 'Ditanggapi',
    });
    await notify(
      title: close ? 'Aspirasi selesai' : 'Aspirasi ditanggapi',
      sub: reply,
      emoji: '💬',
      type: 'aspirasi',
      toUid: a.ownerUid,
    );
  }

  // =====================================================================
  // LOST & FOUND
  // =====================================================================

  Stream<List<LfItem>> lfItemsStream() =>
      _tetap('lfItemsStream:', () => _rawlfItemsStream());

  Stream<List<LfItem>> _rawlfItemsStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('lf_items').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => LfItem.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<LfClaim>> lfClaimsStream() =>
      _tetap('lfClaimsStream:', () => _rawlfClaimsStream());

  Stream<List<LfClaim>> _rawlfClaimsStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('lf_claims').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => LfClaim.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createLfItem(LfItem item) =>
      db.collection('lf_items').doc().set(item.toMap());

  Future<void> createLfClaim(LfClaim claim) async {
    await db.collection('lf_claims').doc().set(claim.toMap());
    final item = await db.collection('lf_items').doc(claim.itemId).get();
    if (item.exists) {
      final owner = (item.data()!['ownerUid'] as String?) ?? '';
      await notify(
        title: 'Klaim barang baru',
        sub: '${claim.by} mengklaim ${claim.itemName}',
        emoji: '🎒',
        type: 'lf',
        toUid: owner,
      );
    }
  }

  Future<void> decideLfClaim({
    required LfClaim claim,
    required bool approve,
  }) async {
    await db.collection('lf_claims').doc(claim.id).update({
      'status': approve ? 'Disetujui' : 'Ditolak',
    });
    if (approve) {
      await db.collection('lf_items').doc(claim.itemId).update({
        'status': 'Diklaim',
        'claimedBy': claim.ownerUid,
      });
    }
    await notify(
      title: approve ? 'Klaim disetujui' : 'Klaim ditolak',
      sub: claim.itemName,
      emoji: '🎒',
      type: 'lf',
      toUid: claim.ownerUid,
    );
  }

  Future<void> closeLfItem(String id) =>
      db.collection('lf_items').doc(id).update({'status': 'Selesai'});

  // =====================================================================
  // FASILITAS & BOOKING
  // =====================================================================

  Stream<List<Facility>> facilitiesStream() =>
      _tetap('facilitiesStream:', () => _rawfacilitiesStream());

  Stream<List<Facility>> _rawfacilitiesStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('facilities').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => Facility.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  Future<void> upsertFacility(Facility f) => db
      .collection('facilities')
      .doc(f.id)
      .set(f.toMap(), SetOptions(merge: true));

  Stream<List<BookingReq>> bookingsStream({String? mineUid}) => _tetap(
      'bookingsStream:${mineUid ?? "*"}',
      () => _rawbookingsStream(mineUid: mineUid));

  Stream<List<BookingReq>> _rawbookingsStream({String? mineUid}) {
    if (!_ready) return Stream.value(const []);
    final q = mineUid == null
        ? db.collection('bookings')
        : db.collection('bookings').where('ownerUid', isEqualTo: mineUid);
    return q.snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => BookingReq.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  /// Ajukan booking. Melempar [Exception] kalau jadwal bentrok (PRD F6).
  Future<void> createBooking(BookingReq b) async {
    final snap = await db
        .collection('bookings')
        .where('facilityId', isEqualTo: b.facilityId)
        .get();
    final existing = snap.docs
        .map((d) => BookingReq.fromDoc(d.id, d.data()))
        .where((o) => o.status == 'Menunggu' || o.status == 'Disetujui');
    for (final o in existing) {
      if (o.bentrokDengan(b)) {
        throw Exception(
            'Jadwal bentrok dengan booking ${o.start}–${o.end} (${o.status}).');
      }
    }
    await db.collection('bookings').doc().set(b.toMap());
    await notify(
      title: 'Pengajuan booking baru',
      sub: '${b.facilityName} · ${fmtDate(b.date)} ${b.start}–${b.end}',
      emoji: '📆',
      type: 'booking',
      toRole: Role.admin.name,
    );
  }

  Future<void> decideBooking({
    required BookingReq b,
    required bool approve,
    String? reason,
  }) async {
    await db.collection('bookings').doc(b.id).update({
      'status': approve ? 'Disetujui' : 'Ditolak',
      if (reason != null) 'reason': reason,
    });
    if (approve) {
      // Booking yang disetujui otomatis muncul di kalender sekolah.
      // ID tetap per booking: menyetujui dua kali (atau menyetujui lalu
      // membatalkan) tidak lagi menggandakan entri kalender.
      await db.collection('agendas').doc('booking-${b.id}').set(AgendaEvent(
            id: '',
            title: 'Booking ${b.facilityName}',
            desc: b.purpose,
            emoji: '📆',
            date: b.date,
            jenis: 'Event Sekolah',
            ownerUid: b.ownerUid,
            ownerName: b.by,
            source: 'booking',
            bookingId: b.id,
          ).toMap());
    }
    await notify(
      title: approve ? 'Booking disetujui' : 'Booking ditolak',
      sub: '${b.facilityName} · ${fmtDate(b.date)} ${b.start}–${b.end}',
      emoji: approve ? '✅' : '⚠️',
      type: 'booking',
      toUid: b.ownerUid,
    );
    await log(
      type: 'booking',
      targetId: b.id,
      targetName: '${b.facilityName} ${fmtDate(b.date)}',
      decision: approve ? 'Disetujui' : 'Ditolak',
      reason: reason,
    );
  }

  Future<void> cancelBooking(String id) =>
      db.collection('bookings').doc(id).update({'status': 'Dibatalkan'});

  // =====================================================================
  // KOPERASI
  // =====================================================================

  /// Daftar produk. `all = true` dipakai layar Kelola (termasuk produk nonaktif).
  Stream<List<Product>> productsStream({bool all = false}) => _tetap(
      'productsStream:$all', () => _rawproductsStream(all: all));

  Stream<List<Product>> _rawproductsStream({bool all = false}) {
    if (!_ready) return Stream.value(const []);
    final col = db.collection('products');
    final q = all ? col : col.where('active', isEqualTo: true);
    return _firstThenLive(
      () async => _mapProducts(await q.get()),
      q.snapshots().tapKoneksi().map(_mapProducts),
    );
  }

  List<Product> _mapProducts(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Product.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  Future<void> upsertProduct(Product p) async {
    if (p.id.isEmpty) {
      await db.collection('products').doc().set(p.toMap());
    } else {
      await db
          .collection('products')
          .doc(p.id)
          .set(p.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteProduct(String id) =>
      db.collection('products').doc(id).delete();

  Stream<List<Order>> ordersStream({String? buyerUid}) => _tetap(
      'ordersStream:${buyerUid ?? "*"}',
      () => _rawordersStream(buyerUid: buyerUid));

  Stream<List<Order>> _rawordersStream({String? buyerUid}) {
    if (!_ready) return Stream.value(const []);
    final q = buyerUid == null
        ? db.collection('orders')
        : db.collection('orders').where('buyerUid', isEqualTo: buyerUid);
    return q.snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => Order.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createOrder(Order o) async {
    await db.collection('orders').doc().set(o.toMap());
    await notify(
      title: 'Pesanan baru masuk',
      sub: '${o.buyerName}: ${o.ringkas}',
      emoji: '🧾',
      type: 'order',
      toRole: Role.koperasi.name,
    );
  }

  /// Ubah status pesanan. Stok berkurang saat pesanan dikonfirmasi (PRD F8).
  Future<void> setOrderStatus({
    required Order o,
    required String status,
    String? note,
  }) async {
    final orderRef = db.collection('orders').doc(o.id);
    // Transaksi + status dibaca ULANG dari server: keputusan dari objek `o`
    // yang tampil di layar bisa basi (dua ketukan cepat, dua perangkat, atau
    // pesanan yang sudah diubah orang lain) sehingga stok bisa terpotong dua
    // kali. Di dalam transaksi, perpindahan statusnya idempoten.
    await db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) {
        throw Exception('Pesanan ini sudah tidak ada.');
      }
      final dari = (snap.data()?['status'] as String?) ?? '';
      final aksi = aksiStok(dari: dari, ke: status);
      for (final line in o.items) {
        final ref = db.collection('products').doc(line.productId);
        final pdoc = await tx.get(ref);
        final stok = (pdoc.data()?['stock'] as num?)?.toInt() ?? 0;
        if (aksi == AksiStok.potong) {
          if (stok < line.qty) {
            throw Exception(
                'Stok ${line.name} tinggal $stok, pesanan meminta ${line.qty}.');
          }
          tx.update(ref, {'stock': stok - line.qty});
        } else if (aksi == AksiStok.kembalikan) {
          tx.update(ref, {'stock': stok + line.qty});
        }
      }
      tx.update(orderRef, {
        'status': status,
        if (note != null) 'note': note,
      });
    });
    await notify(
      title: 'Status pesanan: $status',
      sub: o.ringkas,
      emoji: '🛍️',
      type: 'order',
      toUid: o.buyerUid,
    );
  }

  // =====================================================================
  // NOTIFIKASI & LOG
  // =====================================================================

  Stream<List<AppNotif>> notifsStream() =>
      _tetap('notifsStream:', () => _rawnotifsStream());

  Stream<List<AppNotif>> _rawnotifsStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('notifications').snapshots().tapKoneksi().map((s) {
      final list = s.docs.map((d) => AppNotif.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> notify({
    required String title,
    required String sub,
    String emoji = '🔔',
    String type = 'umum',
    String? toUid,
    String? toRole,
    String? toKelas,
  }) async {
    if (!_ready || auth.currentUser == null) return;
    try {
      await db.collection('notifications').doc().set({
        'title': title,
        'sub': sub,
        'emoji': emoji,
        'type': type,
        if (toUid != null && toUid.isNotEmpty) 'toUid': toUid,
        if (toRole != null) 'toRole': toRole,
        if (toKelas != null) 'toKelas': toKelas,
        'fromUid': uid,
        'readBy': <String>[],
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) debugPrint('notify gagal: $e');
    }
  }

  Future<void> markNotifRead(AppNotif n) async {
    if (n.readForMe) return;
    await db.collection('notifications').doc(n.id).update({
      'readBy': FieldValue.arrayUnion([uid]),
    });
  }

  Stream<List<ApprovalLog>> logsStream() =>
      _tetap('logsStream:', () => _rawlogsStream());

  Stream<List<ApprovalLog>> _rawlogsStream() {
    if (!_ready) return Stream.value(const []);
    return db.collection('approval_logs').snapshots().tapKoneksi().map((s) {
      final list = s.docs
          .map((d) => ApprovalLog.fromDoc(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.at.compareTo(a.at));
      return list;
    });
  }

  Future<void> log({
    required String type,
    required String targetId,
    required String targetName,
    required String decision,
    String? reason,
  }) async {
    if (!_ready || auth.currentUser == null) return;
    try {
      await db.collection('approval_logs').doc().set({
        'type': type,
        'targetId': targetId,
        'targetName': targetName,
        'actorUid': uid,
        'actorName': Session.name,
        'decision': decision,
        if (reason != null) 'reason': reason,
        'at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) debugPrint('log gagal: $e');
    }
  }

  // =====================================================================
  // STORAGE
  // =====================================================================

  Future<String?> uploadImage({
    required String folder,
    required String filename,
    required Uint8List bytes,
  }) async {
    // 1) Supabase Storage (bucket `foto`) — jalur utama, gratis.
    final viaSupabase = await StorageService.uploadImage(
      folder: folder,
      filename: filename,
      bytes: bytes,
    );
    if (viaSupabase != null) return viaSupabase;

    // 2) Cadangan: Firebase Storage (dipakai kalau Supabase belum disetel).
    try {
      final ref = storage.ref(
          'uploads/$uid/$folder/${DateTime.now().millisecondsSinceEpoch}_$filename');
      await ref.putData(bytes);
      return await ref.getDownloadURL();
    } catch (e) {
      if (kDebugMode) debugPrint('upload gagal: $e');
      return null;
    }
  }

  // =====================================================================
  // INTERNAL
  // =====================================================================

  Future<String?> _studentUid(String nis) async {
    try {
      final doc = await db.collection('students').doc(nis).get();
      return doc.data()?['uid'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// UID guru wali kelas untuk sebuah kelas (dipakai denormalisasi rules).
  Future<String> _waliKelasUidFor(String kelas) async {
    if (kelas.isEmpty) return '';
    try {
      final doc = await db.collection('classes').doc(kelas).get();
      return (doc.data()?['waliKelasUid'] as String?) ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Wali murid yang sudah disetujui untuk seorang siswa.
  Future<List<String>> _parentUids(String nis) async {
    try {
      final doc = await db.collection('students').doc(nis).get();
      final list = (doc.data()?['parentUids'] as List?)
          ?.map((e) => '$e')
          .where((e) => e.isNotEmpty)
          .toList();
      return list ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// Lengkapi `parentUids` pada data akademik lama milik siswa ini.
  /// Best-effort: kalau rules menolak (bukan pemilik dokumen), dilewati.
  Future<void> _backfillParent(String nis, String parentUid) async {
    for (final col in ['grades', 'attendance', 'teacher_notes']) {
      try {
        final snap =
            await db.collection(col).where('nis', isEqualTo: nis).get();
        if (snap.docs.isEmpty) continue;
        final batch = db.batch();
        for (final d in snap.docs) {
          batch.update(d.reference, {
            'parentUids': FieldValue.arrayUnion([parentUid]),
          });
        }
        await batch.commit();
      } catch (e) {
        if (kDebugMode) debugPrint('backfill $col dilewati: $e');
      }
    }
  }

  static String _dayKey(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  /// Potongan aman untuk id dokumen: 'Bahasa Indonesia' -> 'bahasa-indonesia'.
  static String _slug(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
