# Ganti kata sandi user oleh admin (lewat aplikasi)

Firebase **melarang klien** mengganti kata sandi akun lain. Satu-satunya jalur
adalah server dengan Admin SDK. Di proyek ini jalurnya `api/ganti-sandi.js`
(fungsi serverless Vercel, tanpa paket tambahan: JWT ditandatangani sendiri
pakai `node:crypto`).

## Aktifkan (sekali saja)

1. Firebase Console → **Project settings** → tab **Service accounts** →
   *Generate new private key* → simpan file JSON.
2. Vercel → project `sekolahku` → **Settings** → **Environment Variables**:
   - Name: `FIREBASE_SERVICE_ACCOUNT`
   - Value: isi file JSON tadi **apa adanya** (satu baris, termasuk `private_key`)
   - Environments: Production (dan Preview bila perlu)
3. **Redeploy** (Deployments → ⋯ → Redeploy) atau push commit baru.

Tanpa variabel itu, endpoint membalas:

```json
{"error": "Layanan ganti sandi belum aktif: FIREBASE_SERVICE_ACCOUNT belum disetel di Vercel."}
```

## Alur di aplikasi

1. User lupa sandi → layar Masuk → **Lupa kata sandi?** → Kirim.
2. Permintaan masuk antrean `reset_requests` (status `Menunggu`).
3. Admin: **Persetujuan → Reset sandi** → kartu berisi email user →
   tombol **Ganti sandi** → isi kata sandi baru dua kali → Simpan.
4. Endpoint memverifikasi ID token pemanggil (tanda tangan dicek dengan
   sertifikat publik Google), memastikan perannya `admin` + `active` di
   Firestore, lalu memanggil Identity Toolkit `accounts:update`. Permintaan
   otomatis ditandai `Selesai`.

## Batas keamanan

- Service account **hanya** ada di environment variable Vercel; tidak pernah
  dikirim ke browser dan tidak boleh masuk repo.
- Endpoint menolak: bukan POST (405), sesi tidak sah (401), bukan admin aktif
  (403), kata sandi < 6 karakter (400), email tidak terdaftar (404).
- Yang belum ada: pencatatan siapa mengganti sandi siapa (audit trail) dan
  rate limit per admin. Kalau perlu, tambahkan tulis ke `approval_logs` di
  fungsi yang sama.
