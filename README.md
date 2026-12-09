# SekolahKu

Aplikasi mobile sekolah negeri (Flutter + Firebase) yang menjadi pusat informasi,
administrasi, dan monitoring antara sekolah, guru, siswa, dan wali murid.

Dibangun mengikuti **PRD Aplikasi Mobile Sekolah Negeri v1.0 (27 November 2026)**.
Prinsip utama PRD: **tugas tetap dikerjakan offline** — aplikasi tidak menyediakan
unggah/pengumpulan tugas, hanya pencatatan nilai, absen, dan catatan guru.

## Menjalankan

```bash
flutter pub get
flutter run                 # Android / Chrome / desktop
flutter test                # 20 unit + widget test
flutter build web --release # build web
```

Backend dibagi dua:

| Bagian | Layanan | Dipakai untuk |
|---|---|---|
| Auth + database | **Firebase** (`sekolahku-app-58bd0`) | login, Firestore (users, nilai, absen, mading, dll.) |
| Penyimpanan gambar | **Supabase Storage** (bucket `foto`, public read) | foto mading, foto pengaduan, foto barang, bukti bayar koperasi |

Firestore hanya menyimpan **URL** gambar (`imageUrl`, `proofUrl`), jadi layar tidak
peduli file-nya ada di mana.

Konfigurasi Supabase ada di `lib/core/supabase_config.dart` (URL + anon/publishable
key; keduanya public dan aman di client). Bisa juga lewat `--dart-define`:

```bash
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
```

Prasyarat Supabase (sekali saja): buat bucket `foto` dengan **Public bucket = ON**,
lalu policy upload untuk anon:

```sql
create policy "foto_upload_anon"
on storage.objects for insert
to anon, authenticated
with check (bucket_id = 'foto');
```

Kalau Supabase belum dikonfigurasi, aplikasi tetap jalan; unggahan otomatis jatuh
ke Firebase Storage (cadangan) lalu menampilkan toast kalau keduanya gagal.

Deploy aturan Firestore:

```bash
firebase deploy --only firestore:rules
```

## Akun demo

Data sekolah sudah terisi: tahun ajaran **2025/2026**, 9 kelas (XA–XIIC), 50 siswa,
12 guru (9 di antaranya wali kelas), 38 akun wali murid, 450 nilai, 300 absen,
16 produk koperasi (dengan foto), 4 mading, 6 agenda, dan 9 fasilitas.

Sandi akun demo **tidak ditulis di repo ini** (repo publik, riwayat git
menyimpannya selamanya). Tanyakan ke pemilik proyek; keduanya ada di
`docs/AKUN SEKOLAHKU.md` yang tidak ikut di-commit.

| Role | Email | Keterangan |
|---|---|---|
| Admin | `admin@sekolahku.id` | akses penuh |
| Guru + wali kelas XA | `guru@sekolahku.id` | Rina Kartika, guru Matematika |
| Guru mapel (non-walas) | `lestari.handayani@sekolahku.id` | Bahasa Indonesia |
| Siswa (NIS 2526001, XA) | `siswa@sekolahku.id` | Nadia Putri Ramadhani |
| Siswa ketua OSIS (XIIA) | `aditya.nugraha@sekolahku.id` | punya jabatan, boleh posting mading |
| Wali murid (anak 2526001) | `wali@sekolahku.id` | Ibu Mega Ramadhani |
| Wali menunggu ACC | `bapak.yusuf.wicaksono@sekolahku.id` | baru aktif setelah disetujui wali kelas |
| Koperasi | `koperasi@sekolahku.id` | Ratna Puspita |

Daftar lengkap 101 akun (guru, siswa, wali): `docs/AKUN SEKOLAHKU.md` (lokal, tidak di-commit).

Akun admin dibuat otomatis saat aplikasi pertama dijalankan (`bootstrapAdmin`).
Akun role lain dibuat admin lewat **Menu → Manajemen pengguna → +**.
Wali murid mendaftar sendiri dari layar masuk (tab **Daftar Wali**).

## Fitur (PRD §8)

| Kode | Fitur | Status |
|---|---|---|
| F1 | Mading & pengumuman (target semua/kelas/role, Draf → Menunggu → Terbit/Ditolak) | ✅ |
| F2 | Kalender agenda (admin = event sekolah, wali kelas = akademik kelasnya, booking) | ✅ |
| F3 | Pengaduan fasilitas (foto, status Diterima → Diproses → Selesai/Ditolak) | ✅ |
| F4 | Lapor & aspirasi (opsi anonim, penanggap admin/wali kelas) | ✅ |
| F5 | Lost & found (Aktif → Diklaim → Selesai + klaim) | ✅ |
| F6 | Booking fasilitas (cek bentrok, persetujuan admin, masuk kalender) | ✅ |
| F7 | Koperasi sisi pembeli (QRIS statis + bukti bayar, status berjenjang) | ✅ |
| F8 | Pengelolaan koperasi (produk, stok, verifikasi, rekap) | ✅ |
| F9 | Nilai (angka + jenis, tanpa lampiran file) | ✅ |
| F10 | Absen (Hadir/Sakit/Izin/Alpa per pertemuan) | ✅ |
| F11 | Catatan guru (visibilitas internal / terlihat) | ✅ |
| F12 | Persetujuan akun (wali murid disetujui wali kelas) | ✅ |
| F13 | Persetujuan tautan wali ↔ anak (bisa lebih dari satu anak) | ✅ |
| F14 | Notifikasi in-app + tanda dibaca | ✅ |
| F15 | Persetujuan/pencabutan ketua organisasi (OSIS/ekskul) | ✅ |
| §10 | Log persetujuan (audit: siapa, kapan, keputusan) | ✅ |

## Peran & status tambahan

- **siswa** — bisa punya status **ketua organisasi** (`jabatan`) → boleh posting
  mading (lewat persetujuan) dan mengajukan booking.
- **guru** — punya daftar **kelas ajar** (`kelasAjar[]`, dicentang admin di
  Manajemen → Pengguna). Guru hanya bisa menginput nilai, absen, dan catatan
  untuk kelas yang diajar, dan hanya untuk mapel yang diampu (`mapel[]`) —
  ditegakkan di UI dan di Firestore Rules. Bisa juga berstatus **wali kelas**
  (`waliKelas`) → menyetujui akun & tautan wali murid kelasnya, menanggapi
  aspirasi kelasnya, menambah agenda akademik kelasnya.
- **wali murid** — mendaftar mandiri, disetujui wali kelas, dapat tertaut ke
  lebih dari satu anak (pemilih anak di beranda).
- **admin** — membuat akun, menetapkan jabatan & wali kelas, semua persetujuan,
  manajemen kelas/siswa, audit log.
- **koperasi** — produk, stok, verifikasi bukti bayar, status pesanan, rekap.

## Model data

```
users/{uid}            uid, email, name, role, active, nis, kelas, nip, mapel[],
                       kelasAjar[], waliKelas, jabatan{jenis,nama,sampai}, phone
classes/{namaKelas}    nama, waliKelasUid, waliKelasName, tahunAjaran
students/{nis}         name, kelas, uid, parentUids[], tahunAjaran
parent_links/{nis}     studentId, studentName, kelas, parentUid, parentName,
                       waliKelasUid, status, reason
grades/{id}            nis, kelas, mapel, jenis, nilai, tanggal, guruUid,
                       studentUid, parentUids[]
attendance/{id}        id = nis-yyyymmdd-pertemuan-mapel; nis, kelas, mapel,
                       tanggal, status, pertemuan, guruUid, studentUid, parentUids[]
teacher_notes/{id}     nis, kelas, text, visibility, guruUid, studentUid, parentUids[]
madings/{id}           title, body, cat, emoji, targetType, targetValue, status,
                       ownerUid, pinned, createdAt, publishedAt
agendas/{id}           title, desc, date, jenis, kelas, ownerUid, source, bookingId
complaints/{id}        loc, desc, imageUrl, status, note, ownerUid, kelas
aspirations/{id}       body, anon, by, ownerUid, kelas, waliKelasUid, status, reply
lf_items/{id}          name, kind, where, when, imageUrl, status, ownerUid
lf_claims/{id}         itemId, itemName, by, ownerUid, desc, status
facilities/{id}        name, emoji, location, active
bookings/{id}          facilityId, date, start, end, purpose, status, ownerUid
products/{id}          name, price, stock, cat, emoji, active
orders/{id}            buyerUid, items[], total, method, proofUrl, status
notifications/{id}     title, sub, toUid|toRole|toKelas, readBy[]
approval_logs/{id}     type, targetId, targetName, actorUid, decision, reason, at
```

### Catatan keamanan

`studentUid` dan `parentUids` sengaja didenormalisasi ke dokumen akademik supaya
**query** siswa/wali bisa diverifikasi `firestore.rules` (rules tidak bisa
membandingkan `resource.data` dengan hasil `get()` pada operasi list).
Hal yang sama berlaku untuk `waliKelasUid` pada `parent_links` dan `aspirations`.

Guru dibatasi lewat `kelasAjar[]` di dokumen `users`. Karena rules memeriksa
keanggotaan kelas dari `get()`, query daftar nilai/absen tidak bisa memakai
filter "semua kelas" — klien membaca per kelas (`where kelas == k`) lalu
menggabungkannya (`_mergedByKelas` di `firebase_service.dart`). Akibat lain: id
dokumen `attendance` menyertakan mapel supaya dua guru di kelas yang sama tidak
saling menimpa presensi di tanggal & pertemuan yang sama.

Aturan akses lengkap ada di [`firestore.rules`](firestore.rules); aturan yang
tidak tercantum = **DENY**.

## Struktur kode

```
lib/
  models/        role, user, session, academic, content, layanan, koperasi, notif
  services/      firebase_service (satu pintu data), auth_service
  views/
    auth/        masuk + daftar wali murid
    home/        shell 5 tab + beranda per role + role gate
    mading/      daftar, detail, form + persetujuan admin
    kalender/    kalender bulanan + form agenda
    akademik/    nilai, absen, catatan guru
    layanan/     pengaduan, aspirasi, lost & found
    booking/     booking fasilitas
    koperasi/    belanja, pesanan, kelola
    admin/       pusat persetujuan, manajemen pengguna/kelas/siswa
    notif/       lonceng + riwayat notifikasi
  widgets/       design system (Card2, Pill, AppPage, dll)
```

## Yang belum termasuk (di luar lingkup PRD §4.2)

- Unggah/pengumpulan tugas, pembelajaran daring, kuis/ujian online.
- Payment gateway otomatis (koperasi memakai QRIS statis + bukti bayar manual).
- Multi-sekolah / integrasi Dapodik.
