// Ganti kata sandi user lain oleh admin — satu-satunya jalur yang bisa,
// karena Firebase client SDK tidak mengizinkan app mengganti sandi user lain.
//
// Fungsi serverless Vercel ini memakai service account (Admin SDK lewat REST)
// yang disimpan di environment variable FIREBASE_SERVICE_ACCOUNT.
// Tanpa variabel itu, endpoint membalas 503 dan aplikasi menampilkan pesan.
//
// Keamanan: pemanggil harus admin aktif. ID token Firebase-nya diverifikasi
// tanda tangannya dengan sertifikat publik Google, lalu perannya dicek di
// Firestore. Service account tidak pernah dikirim ke klien.

const crypto = require('node:crypto');

const PROJECT = 'sekolahku-app-58bd0';
const CERTS_URL =
  'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com';

const balas = (res, kode, isi) => res.status(kode).json(isi);
const b64 = (s) => Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');

function ambilKlaim(idToken) {
  const bagian = String(idToken).split('.');
  if (bagian.length !== 3) return null;
  const kepala = JSON.parse(b64(bagian[0]).toString());
  const klaim = JSON.parse(b64(bagian[1]).toString());
  if (kepala.alg !== 'RS256' || !kepala.kid) return null;
  if (klaim.aud !== PROJECT) return null;
  if (klaim.iss !== 'https://securetoken.google.com/' + PROJECT) return null;
  if (!klaim.sub || (klaim.exp || 0) * 1000 < Date.now()) return null;
  return { klaim, tandaTangan: b64(bagian[2]), kid: kepala.kid,
           data: Buffer.from(bagian[0] + '.' + bagian[1]) };
}

async function tandaTanganSah(idToken) {
  const t = ambilKlaim(idToken);
  if (!t) return null;
  const r = await fetch(CERTS_URL);
  if (!r.ok) throw new Error('sertifikat Google tidak terbaca');
  const sertifikat = (await r.json())[t.kid];
  if (!sertifikat) return null;
  const sah = crypto.createVerify('RSA-SHA256').update(t.data).verify(sertifikat, t.tandaTangan);
  return sah ? t.klaim.sub : null;
}

async function tokenAdmin() {
  let sa;
  try {
    sa = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT || '');
  } catch (_) {
    throw new Error('FIREBASE_SERVICE_ACCOUNT bukan JSON yang sah');
  }
  if (!sa.client_email || !sa.private_key) {
    throw new Error('FIREBASE_SERVICE_ACCOUNT tidak lengkap');
  }
  const detik = Math.floor(Date.now() / 1000);
  const kepala = Buffer.from(JSON.stringify({ alg: 'RS256', typ: 'JWT' })).toString('base64url');
  const isi = Buffer.from(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/identitytoolkit https://www.googleapis.com/auth/datastore',
      aud: 'https://oauth2.googleapis.com/token',
      iat: detik,
      exp: detik + 3600,
    }),
  ).toString('base64url');
  const tanda = crypto
    .createSign('RSA-SHA256')
    .update(kepala + '.' + isi)
    .sign(sa.private_key, 'base64url');
  const r = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: kepala + '.' + isi + '.' + tanda,
    }),
  });
  if (!r.ok) throw new Error('gagal mengambil token admin (' + r.status + ')');
  return (await r.json()).access_token;
}

async function adminAktif(uid, token) {
  const url =
    'https://firestore.googleapis.com/v1/projects/' + PROJECT +
    '/databases/(default)/documents/users/' + encodeURIComponent(uid);
  const r = await fetch(url, { headers: { Authorization: 'Bearer ' + token } });
  if (!r.ok) return false;
  const f = (await r.json()).fields || {};
  return f.role?.stringValue === 'admin' && f.active?.booleanValue === true;
}

async function uidDariEmail(email, token) {
  const r = await fetch(
    'https://identitytoolkit.googleapis.com/v1/projects/' + PROJECT + '/accounts:lookup',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
      body: JSON.stringify({ email: [email] }),
    },
  );
  const j = await r.json();
  return j.users && j.users[0] ? j.users[0].localId : null;
}

module.exports = async (req, res) => {
  if (req.method !== 'POST') return balas(res, 405, { error: 'Metode tidak didukung' });
  if (!process.env.FIREBASE_SERVICE_ACCOUNT) {
    return balas(res, 503, {
      error: 'Layanan ganti sandi belum aktif: FIREBASE_SERVICE_ACCOUNT belum disetel di Vercel.',
    });
  }

  const idToken = (req.headers.authorization || '').replace(/^Bearer\s+/i, '');
  let adminUid = null;
  try {
    adminUid = await tandaTanganSah(idToken);
  } catch (e) {
    return balas(res, 500, { error: 'Verifikasi sesi gagal.' });
  }
  if (!adminUid) return balas(res, 401, { error: 'Sesi tidak sah. Masuk ulang sebagai admin.' });

  const { email, password } = req.body || {};
  if (!email || typeof password !== 'string' || password.length < 6) {
    return balas(res, 400, { error: 'Email dan kata sandi minimal 6 karakter wajib diisi.' });
  }

  try {
    const token = await tokenAdmin();
    if (!(await adminAktif(adminUid, token))) {
      return balas(res, 403, { error: 'Hanya admin aktif yang boleh mengganti kata sandi.' });
    }
    const target = await uidDariEmail(email, token);
    if (!target) return balas(res, 404, { error: 'Akun dengan email itu tidak ditemukan.' });

    const r = await fetch(
      'https://identitytoolkit.googleapis.com/v1/projects/' + PROJECT + '/accounts:update',
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
        body: JSON.stringify({ localId: target, password }),
      },
    );
    const j = await r.json();
    if (!r.ok) {
      return balas(res, 400, { error: j.error?.message || 'Gagal mengganti kata sandi.' });
    }
    return balas(res, 200, { ok: true, email });
  } catch (e) {
    return balas(res, 500, { error: String(e.message || e).slice(0, 160) });
  }
};
