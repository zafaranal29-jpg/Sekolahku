# Setup Supabase Storage (khusus foto)

Supabase dipakai **hanya** untuk menyimpan foto. Semua data lain tetap di Firebase
Firestore. Bucket yang dipakai: **`foto`** (public read, upload lewat anon key).

- URL: `https://qffuuchmgpyzufpwyugp.supabase.co`
- Key: `lib/core/supabase_config.dart` (publishable/anon key — aman ada di repo)

## Kenapa perlu langkah manual ini

Uji langsung ke Storage API menunjukkan:

```
POST /storage/v1/object/foto/_selftest/a.jpg   -> 403 "new row violates row-level security policy"
GET  /storage/v1/object/public/foto/...jpg     -> 200 (baca publik sudah jalan)
```

Artinya **baca** foto sudah jalan, tapi **unggah** dari aplikasi ditolak karena
policy (RLS) untuk `insert` ke bucket `foto` belum aktif. Hanya bisa dibuat dari
dashboard Supabase (butuh service role / SQL editor) — tidak bisa dari kode app.

## Langkah (sekali saja, ±2 menit)

1. Buka https://supabase.com/dashboard → pilih project `qffuuchmgpyzufpwyugp`.
2. Menu **Storage** → pastikan bucket `foto` ada dan **Public bucket = ON**.
   Kalau belum ada, buat: nama `foto`, centang Public.
3. Menu **SQL Editor** → **New query** → tempel SQL berikut → **Run**:

```sql
-- izinkan semua orang (anon) mengunggah foto ke bucket 'foto'
create policy "foto_insert_anon"
on storage.objects for insert
to anon
with check (bucket_id = 'foto');

-- izinkan menimpa/mengganti foto (upsert) bila nama file sama
create policy "foto_update_anon"
on storage.objects for update
to anon
using (bucket_id = 'foto');

-- baca publik
create policy "foto_read_public"
on storage.objects for select
to anon
using (bucket_id = 'foto');

-- izinkan hapus (dipakai saat admin/guru menghapus foto lamanya)
create policy "foto_delete_anon"
on storage.objects for delete
to anon
using (bucket_id = 'foto');
```

> Kalau muncul error `policy "..." already exists`, lewati baris itu (berarti sudah ada).

4. Uji ulang dari PowerShell/terminal (harus balas `200`, bukan 403):

```bash
curl -i -X POST "https://qffuuchmgpyzufpwyugp.supabase.co/storage/v1/object/foto/produk/uji.jpg" \
  -H "apikey: <SUPABASE_ANON_KEY>" -H "Content-Type: image/jpeg" --data-binary @uji.jpg
```

## Kalau tidak mau repot (alternatif)

Aplikasi tetap jalan: kartu foto hanya menampilkan placeholder abu + ikon
(`FotoBox`) dan tombol simpan produk/mading tetap menyimpan data (tanpa foto).
Jadi fitur tidak error — cuma foto tidak tersimpan. Perbaiki kapan saja dengan
SQL di atas.

## Catatan teknis

- Path foto yang dipakai app: `produk/<slug>-<millis>.jpg`, `mading/<slug>-<millis>.jpg`,
  `layanan/<slug>-<millis>.jpg`, `lampiran/<slug>-<millis>.<ext>`.
- URL publik yang disimpan ke Firestore:
  `<url>/storage/v1/object/public/foto/<path>` (lihat `StorageService`).
- Foto contoh (seed) diambil dari stok bebas (Unsplash/Pexels/Commons) sudah
  tersimpan sebagai URL Supabase di field `imageUrl` dokumen `products` & `madings`.
