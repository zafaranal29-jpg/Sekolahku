# Audit Sistem SekolahKu — 7 Desember 2026

Ruang lingkup: keamanan (Firestore/Storage rules, header HTTP, kredensial),
backend (model data, validasi server, indeks, ketahanan), frontend (bundle,
aksesibilitas, metadata, penanganan galat), dan operasional (tes, CI,
pemantauan). Metode: pembacaan kode + aturan, uji izin langsung ke Firestore
REST dengan token akun nyata, dan pemeriksaan header produksi.

## Ringkasan

| Area | Nilai | Catatan |
|---|---|---|
| Aturan Firestore | **A−** | 19/19 koleksi punya aturan; 2 celah eskalasi ditutup hari ini |
| Header & transport | **B+** | HSTS + CSP + anti-clickjacking aktif (baru) |
| Model data | **B** | Denormalisasi (`parentUids`, `studentUid`) benar; tanggal masih ISO string |
| Kualitas kode | **A−** | 0 error/warning analyzer, 0 TODO, 86 tes lulus |
| Kinerja web | **C** | Bundle 42 MB (37 MB CanvasKit) |
| Operasional | **C** | Belum ada CI, App Check, pemantauan galat, atau tes rules di repo |

## Temuan yang sudah diperbaiki (hari ini)

| # | Tingkat | Temuan | Bukti | Perbaikan |
|---|---|---|---|---|
| 1 | **Kritis** | Siapa pun yang mendaftar akun auth baru bisa menulis dokumen `users/{uid}` dengan `email: admin@sekolahku.id` + `role: admin` → **jadi admin**. Aturan memercayai field kiriman klien. | `firestore.rules` cabang `create` users | Email diambil dari `request.auth.token.email` (tidak bisa dipalsukan). Uji: **403** |
| 2 | **Kritis** | Wali bisa **menyetujui tautan anaknya sendiri**: isi `waliKelasUid` dengan uid sendiri saat mengajukan, lalu `update` status → `Disetujui`. | `parent_links` `create`/`update` | `waliKelasUid` wajib sama dengan wali kelas di dokumen `classes`; `update` hanya untuk guru wali kelas dari kelas itu; identitas tautan tidak boleh diubah. Uji: **403** (wali) vs **200** (wali kelas asli) |
| 3 | Tinggi | Guru bisa membaca **seluruh koleksi `users`** (email + no. HP semua wali & siswa). | `allow read: if ... iAmGuru()` | Guru hanya boleh dokumen siswa di `kelasAjar`-nya. Uji: query seluruh users **403** |
| 4 | Tinggi | `linkApproved()` hanya mengenal ID lama `parent_links/{nis}`, padahal dokumen baru `{nis}__{uid}` → wali tidak bisa membaca dokumen anaknya sendiri. | `linkApproved()` | Mendukung kedua format. Uji: baca siswa anak **200**, siswa lain **403** |
| 5 | Tinggi | Produksi tanpa CSP, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy` → rentan clickjacking & sniffing. | `curl -I` live | Ditambahkan di `vercel.json` untuk semua rute |
| 6 | Sedang | `web/index.html` tanpa `viewport` dan `theme-color`; tanpa metadata berbagi (OG/Twitter); `lang` kosong. | `web/index.html` | `lang="id"`, viewport, theme-color navy, OG/Twitter |

## Matriks uji izin (dijalankan langsung ke Firestore produksi)

15 skenario, **15 sesuai harapan**. Ringkas:

| Aktor | Permintaan | Hasil |
|---|---|---|
| Guru | baca `users/{diri}` / `users/{siswa kelas ajar}` | 200 / 200 |
| Guru | baca `users/{wali}` / `users/{admin}` / query semua users | 403 / 403 / 403 |
| Wali | baca `users/{diri}` / `users/{guru}` | 200 / 403 |
| Wali | baca `students/{anak}` / `students/{siswa lain}` | 200 / 403 |
| Wali | ubah status tautannya sendiri | 403 |
| Guru wali kelas | setujui tautan kelasnya | 200 |
| Wali | ajukan tautan dengan `waliKelasUid` = dirinya | 403 |
| Akun baru | tulis `users` dengan email admin + role admin | 403 |

Skrip: `audit/uji-rules2.py` (tidak pernah mencetak token/password).

## Masih terbuka — prioritas berikutnya

| # | Tingkat | Temuan | Dampak | Saran |
|---|---|---|---|---|
| 7 | Tinggi | Kredensial admin demo tidak cocok: `admin@sekolahku.id` menolak password yang sama dengan akun demo lain. | Demo admin tidak bisa dimasuki | Reset lewat Firebase Console (Authentication → Reset password) lalu samakan dengan dokumentasi |
| 8 | Tinggi | Aturan Firestore tidak punya tes di repo. Semua celah di atas hanya ketahuan lewat audit manual. | Regresi keamanan tidak terdeteksi | Emulator + `@firebase/rules-unit-testing`, jalankan di CI |
| 9 | Tinggi | Tidak ada App Check. | Siapa pun bisa memanggil Firestore dengan konfigurasi publik | Aktifkan reCAPTCHA Enterprise (web) mode *enforce* |
| 10 | Sedang | `orders` boleh dibuat dengan `total`, `status`, dan `buyerUid` bebas. | Pesanan koperasi bisa dipalsukan (harga 0, status "Selesai") | Validasi di rules atau pindahkan pembuatan pesanan ke Cloud Function |
| 11 | Sedang | `notifications` & `approval_logs` boleh dibuat pengguna aktif mana pun. | Notifikasi palsu / jejak audit bisa dipalsukan | Batasi ke admin/koperasi + validasi field |
| 12 | Sedang | Storage: semua berkas bisa dibaca semua pengguna login; tanpa batas ukuran/tipe. | Foto layanan/lost&found terbaca lintas pengguna; unggahan besar | `size < 5 MB`, `contentType.matches('image/.*')`, batasi baca per pemilik/admin |
| 13 | Sedang | Bundle 42 MB (CanvasKit 37 MB). | Muat lambat di jaringan sekolah | Renderer lebih ringan / pemuatan bertahap, plus cache immutable |
| 14 | Sedang | Tanpa CI: analyze, tes, dan build hanya dijalankan manual. | Build rusak bisa lolos ke produksi | GitHub Actions: `flutter analyze` + `flutter test` + build web |
| 15 | Rendah | Tanggal disimpan sebagai string ISO, bukan `Timestamp`. | Urutan/rentang tanggal tidak bisa diquery di server | Migrasi bertahap + konversi saat baca |
| 16 | Rendah | Fungsi rules tak terpakai (`iAmWali`, `myKelas`, `myNis`). | Peringatan deploy | Hapus saat menyentuh file itu lagi |
| 17 | Rendah | Service worker PWA menyajikan bundle lama sampai dua kali reload. | Pengguna melihat versi usang | Prompt "versi baru tersedia" + `skipWaiting` |

## Catatan metode

- Uji izin memakai akun demo nyata (guru wali kelas XA, wali, siswa) lewat
  Identity Toolkit + Firestore REST; akun uji eskalasi dibuat lalu dihapus.
- Header produksi diperiksa dengan `curl -I https://sekolahku-iota.vercel.app`.
- Kualitas kode: `flutter analyze` (0 error/warning), `flutter test` (86 lulus).

## Catatan insiden saat penerapan (dan pelajarannya)

CSP versi pertama memuat `www.gstatic.com` di `script-src` tetapi **tidak** di
`connect-src`. Akibatnya `canvaskit.wasm` (diambil lewat `fetch` dari gstatic)
diblokir, mesin Flutter tidak pernah menyala, dan layar tunggu navy bertahan
>30 detik di produksi. Gejalanya menipu: `main.dart.js` dan `canvaskit.js`
terunduh normal, hanya wasm yang hilang.

Perbaikan: `connect-src` ditambah `https://*.gstatic.com` dan
`https://storage.googleapis.com`. Diuji lokal lewat `audit/serve_csp.py`
(menyajikan `build/web` dengan header persis dari `vercel.json`) sebelum
dideploy, lalu diverifikasi di produksi: `flutter-view` muncul < 5 detik dan
`canvaskit.wasm` termuat.

**Aturan untuk ke depan:** setiap mengubah CSP, uji dulu dengan
`python audit/serve_csp.py 8131` — jangan langsung push.

## Status akhir

- Commit: `6adff12` (rules + header + metadata) dan `39e40a5` (perbaikan CSP).
- `main.dart.js` produksi tetap `4a2e4db1ca0fd9fd680393cb83164512` (tidak
  berubah — hanya HTML, bootstrap, rules, dan header yang berubah).
- Verifikasi produksi: header keamanan aktif, viewport + theme-color aktif,
  aplikasi merender form login.
- Tindakan yang menunggu pemilik akun: reset password `admin@sekolahku.id`
  (lihat temuan #7) — tidak bisa dilakukan dari sisi kode.

