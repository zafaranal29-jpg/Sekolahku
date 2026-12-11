// Titip unggah foto: browser → endpoint ini (satu domain dengan aplikasi) →
// Supabase Storage. Dipakai sebagai cadangan kalau browser pengguna tidak bisa
// menghubungi *.supabase.co langsung (jaringan sekolah/kantor, pemblokir iklan,
// DNS operator). Aturan QRIS tidak berubah: bukti bayar tetap harus berupa foto.
//
// Keamanan:
// - pemanggil harus sudah masuk (ID token Firebase diverifikasi tanda tangannya
//   dengan sertifikat publik Google, sama seperti api/ganti-sandi.js);
// - folder dibatasi daftar putih, nama berkas dibersihkan, hanya gambar/PDF,
//   dan ukurannya dibatasi;
// - kunci yang dipakai di sini adalah "publishable/anon key" Supabase — memang
//   kunci publik, nilainya sudah ikut terkirim di bundel aplikasi (lihat
//   lib/core/supabase_config.dart). Tidak ada rahasia tambahan di berkas ini.

const crypto = require('node:crypto');

const PROJECT = 'sekolahku-app-58bd0';
const CERTS_URL =
  'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com';

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://qffuuchmgpyzufpwyugp.supabase.co';
const SUPABASE_KEY =
  process.env.SUPABASE_ANON_KEY || 'sb_publishable_eK8sMDXOLB24nZ_sWkkHmA_xnZqSeNQ';
const BUCKET = 'foto';

const FOLDER_DIIZINKAN = new Set(['bukti-bayar', 'mading', 'produk', 'qris', 'koperasi', 'foto']);
const UKURAN_MAKS = 6 * 1024 * 1024;

const balas = (res, kode, isi) => res.status(kode).json(isi);
const b64 = (s) => Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');

// --------------------------------------------------------------------------
// Verifikasi ID token Firebase (tanpa SDK, tanpa service account)
// --------------------------------------------------------------------------

let cacheSertifikat = { sampai: 0, isi: {} };

function ambilKlaim(idToken) {
  const bagian = String(idToken).split('.');
  if (bagian.length !== 3) return null;
  let kepala;
  let klaim;
  try {
    kepala = JSON.parse(b64(bagian[0]).toString());
    klaim = JSON.parse(b64(bagian[1]).toString());
  } catch (_) {
    return null;
  }
  if (kepala.alg !== 'RS256' || !kepala.kid) return null;
  if (klaim.aud !== PROJECT) return null;
  if (klaim.iss !== 'https://securetoken.google.com/' + PROJECT) return null;
  if (!klaim.sub || (klaim.exp || 0) * 1000 < Date.now()) return null;
  return { klaim, kid: kepala.kid, tandaTangan: b64(bagian[2]), data: Buffer.from(bagian[0] + '.' + bagian[1]) };
}

async function sertifikat(kid) {
  if (Date.now() > cacheSertifikat.sampai) {
    const r = await fetch(CERTS_URL);
    if (!r.ok) throw new Error('sertifikat Google tidak terbaca');
    const cc = (r.headers.get('cache-control') || '').match(/max-age=(\d+)/);
    cacheSertifikat = { isi: await r.json(), sampai: Date.now() + (cc ? Number(cc[1]) : 3600) * 1000 };
  }
  return cacheSertifikat.isi[kid];
}

async function uidSah(idToken) {
  const t = ambilKlaim(idToken);
  if (!t) return null;
  const sert = await sertifikat(t.kid);
  if (!sert) return null;
  const sah = crypto.createVerify('RSA-SHA256').update(t.data).verify(sert, t.tandaTangan);
  return sah ? t.klaim.sub : null;
}

// --------------------------------------------------------------------------
// Badan permintaan (biner mentah)
// --------------------------------------------------------------------------

function bacaBadan(req) {
  return new Promise((resolve, reject) => {
    const potongan = [];
    let total = 0;
    req.on('data', (c) => {
      total += c.length;
      if (total > UKURAN_MAKS) {
        reject(new Error('TERLALU_BESAR'));
        req.destroy();
        return;
      }
      potongan.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(potongan)));
    req.on('error', reject);
  });
}

const bersihkanNama = (nama) => {
  const dasar = String(nama || 'foto.jpg').split(/[/\\]/).pop();
  const bersih = dasar.replace(/[^A-Za-z0-9._-]/g, '_');
  if (!bersih) return 'foto.jpg';
  return bersih.length > 80 ? bersih.slice(-80) : bersih;
};

module.exports = async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method !== 'POST') return balas(res, 405, { error: 'Metode tidak didukung' });

  const idToken = (req.headers.authorization || '').replace(/^Bearer\s+/i, '');
  let uid = null;
  try {
    uid = await uidSah(idToken);
  } catch (e) {
    return balas(res, 500, { error: 'Verifikasi sesi gagal: ' + e.message });
  }
  if (!uid) return balas(res, 401, { error: 'Sesi tidak sah. Masuk ulang lalu coba lagi.' });

  const folder = String(req.query.folder || '').trim();
  if (!FOLDER_DIIZINKAN.has(folder)) return balas(res, 400, { error: 'Folder tidak diizinkan' });

  const tipe = String(req.headers['content-type'] || 'image/jpeg').split(';')[0].trim();
  if (!/^image\//.test(tipe) && tipe !== 'application/pdf') {
    return balas(res, 415, { error: 'Hanya gambar atau PDF yang boleh diunggah' });
  }

  let isi;
  try {
    isi = await bacaBadan(req);
  } catch (e) {
    if (e.message === 'TERLALU_BESAR') return balas(res, 413, { error: 'Berkas lebih dari 6 MB' });
    return balas(res, 400, { error: 'Badan permintaan tidak terbaca' });
  }
  if (!isi || isi.length === 0) return balas(res, 400, { error: 'Berkas kosong' });

  const nama = `${Date.now()}_${bersihkanNama(req.query.name)}`;
  const path = `${folder}/${nama}`;

  try {
    const r = await fetch(`${SUPABASE_URL}/storage/v1/object/${BUCKET}/${path}`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY,
        'Content-Type': tipe,
        'Cache-Control': 'public, max-age=31536000',
        'x-upsert': 'true',
      },
      body: isi,
    });
    if (!r.ok) {
      const teks = (await r.text()).slice(0, 200);
      return balas(res, 502, { error: 'Penyimpanan menolak berkas', status: r.status, detail: teks });
    }
  } catch (e) {
    return balas(res, 502, { error: 'Tidak bisa menghubungi penyimpanan: ' + e.message });
  }

  return balas(res, 200, {
    url: `${SUPABASE_URL}/storage/v1/object/public/${BUCKET}/${path}`,
    path,
  });
};
