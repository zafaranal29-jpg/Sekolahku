"""Uji aturan orders / notifications / storage ke produksi (REST).

Hanya mencetak status HTTP dan hasil PASS/FAIL — token, password, dan isi
kredensial tidak pernah dicetak. Data uji selalu dihapus lagi oleh admin.
"""
import base64, json, re, time, urllib.parse, urllib.request, urllib.error
import os

# Sandi tidak disimpan di repo (publik): ekspor SEKOLAHKU_PASS sebelum menjalankan.
SANDI_ADMIN = os.environ.get("SEKOLAHKU_PASS")
if not SANDI_ADMIN:
    raise SystemExit("Setel dulu: export SEKOLAHKU_PASS=<sandi admin>")

AKAR = r"C:\flutter\sekolahku_revisi"
KUNCI = re.search(r"apiKey:\s*'([^']+)'",
                  open(AKAR + r"\lib\firebase_options.dart", encoding="utf-8").read()).group(1)
README = open(AKAR + r"\README.md", encoding="utf-8").read()
PW = re.search(r"Password semua akun: `([^`]+)`", README).group(1)
BASE = ("https://firestore.googleapis.com/v1/projects/sekolahku-app-58bd0/"
        "databases/(default)/documents")
BUCKET = "sekolahku-app-58bd0.firebasestorage.app"
STOR = "https://firebasestorage.googleapis.com/v0/b/%s/o" % BUCKET

hasil = []


def catat(nama, dapat, harap):
    ok = (dapat == harap)
    hasil.append(ok)
    print("  %s %-52s dapat %s · harap %s" % ("LULUS" if ok else "GAGAL", nama, dapat, harap))


def masuk(email, pw=None):
    req = urllib.request.Request(
        "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + KUNCI,
        data=json.dumps({"email": email, "password": pw or PW, "returnSecureToken": True}).encode(),
        headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        d = json.load(r)
        return d["idToken"], d["localId"]


def kirim(url, tok, metode="GET", isi=None, tipe="application/json", mentah=None):
    data = mentah if mentah is not None else (json.dumps(isi).encode() if isi is not None else None)
    req = urllib.request.Request(url, data=data, method=metode,
                                 headers={"Authorization": "Bearer " + tok, "Content-Type": tipe})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            txt = r.read()
            return r.status, (json.loads(txt) if txt and tipe == "application/json" else {})
    except urllib.error.HTTPError as e:
        return e.code, {}


def tulis(koleksi, tok, fields):
    st, j = kirim(BASE + "/" + koleksi, tok, "POST", {"fields": fields})
    return st, (j.get("name", "").split("/")[-1] if st == 200 else None)


def hapus(koleksi, tok, doc):
    return kirim(BASE + "/" + koleksi + "/" + doc, tok, "DELETE")[0]


def s(v):
    return {"stringValue": v}


def i(v):
    return {"integerValue": str(v)}


def arr(*vals):
    return {"arrayValue": {"values": [{"stringValue": v} for v in vals]}}


admin, admin_uid = masuk("admin@sekolahku.id", SANDI_ADMIN)
siswa, siswa_uid = masuk("siswa@sekolahku.id")
guru, guru_uid = masuk("guru@sekolahku.id")
print("akun: admin & siswa & guru siap\n")

pesanan_sah = {
    "buyerUid": s(siswa_uid),
    "buyerName": s("Uji Otomatis"),
    "items": {"arrayValue": {"values": [{"mapValue": {"fields": {
        "productId": s("uji"), "name": s("Air Mineral"), "price": i(4000), "qty": i(1)}}}]}},
    "total": i(4000),
    "method": s("Tunai"),
    "status": s("Menunggu Verifikasi"),
    "createdAt": s(time.strftime("%Y-%m-%dT%H:%M:%S")),
}

print("ORDERS")
n = dict(pesanan_sah); n["total"] = i(0)
catat("pesanan total 0 ditolak", tulis("orders", siswa, n)[0], 403)
n = dict(pesanan_sah); n["status"] = s("Selesai")
catat("pesanan mengaku sudah selesai ditolak", tulis("orders", siswa, n)[0], 403)
n = dict(pesanan_sah); n["method"] = s("QRIS")
catat("pesanan QRIS tanpa bukti bayar ditolak", tulis("orders", siswa, n)[0], 403)
n = dict(pesanan_sah); n["buyerUid"] = s(guru_uid)
catat("pesanan atas nama orang lain ditolak", tulis("orders", siswa, n)[0], 403)
st, order_id = tulis("orders", siswa, pesanan_sah)
catat("pesanan sah diterima", st, 200)
if order_id:
    catat("siswa hapus pesanannya sendiri ditolak", hapus("orders", siswa, order_id), 403)

print("\nNOTIFICATIONS")
notif = {"title": s("Uji otomatis"), "sub": s("abaikan"), "type": s("umum"),
         "readBy": arr(), "createdAt": s(time.strftime("%Y-%m-%dT%H:%M:%S"))}
n = dict(notif)
catat("notifikasi tanpa fromUid ditolak", tulis("notifications", siswa, n)[0], 403)
n = dict(notif); n["fromUid"] = s(guru_uid)
catat("notifikasi mengaku dikirim orang lain ditolak", tulis("notifications", siswa, n)[0], 403)
n = dict(notif); n["fromUid"] = s(siswa_uid); n["toRole"] = s("siswa")
catat("siswa siaran ke semua siswa ditolak", tulis("notifications", siswa, n)[0], 403)
n = dict(notif); n["fromUid"] = s(siswa_uid); n["toUid"] = s(guru_uid)
st, nid_target = tulis("notifications", siswa, n)
catat("siswa notif bertarget ke guru diterima", st, 200)
n = dict(notif); n["fromUid"] = s(siswa_uid); n["toRole"] = s("koperasi")
st, nid_staf = tulis("notifications", siswa, n)
catat("siswa siaran ke koperasi diterima", st, 200)
n = dict(notif); n["fromUid"] = s(guru_uid); n["toRole"] = s("siswa")
st, nid_guru = tulis("notifications", guru, n)
catat("guru siaran ke siswa diterima", st, 200)

print("\nSTORAGE (Firebase)")
png = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
)
nama_uji = "uploads/%s/uji-otomatis.png" % siswa_uid


def unggah(tok, nama, isi, tipe):
    url = STOR + "?uploadType=media&name=" + urllib.parse.quote(nama, safe="")
    try:
        req = urllib.request.Request(url, data=isi, method="POST",
                                     headers={"Authorization": "Bearer " + tok, "Content-Type": tipe})
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status
    except urllib.error.HTTPError as e:
        return e.code


uji = unggah(siswa, nama_uji, png, "image/png")
if uji in (400, 404):
    print("  DILEWATI — Firebase Storage belum diaktifkan di project ini")
    nama_uji = None
else:
    catat("unggah teks biasa ditolak", unggah(siswa, nama_uji, b"bukan gambar", "text/plain"), 403)
    catat("unggah PNG kecil diterima", uji, 200)
    catat("unggah PNG 6 MB ditolak",
          unggah(siswa, nama_uji, png + b"\x00" * (6 * 1024 * 1024), "image/png"), 403)
    catat("unggah ke folder orang lain ditolak",
          unggah(siswa, "uploads/%s/curang.png" % guru_uid, png, "image/png"), 403)

print("\nBERSIH-BERSIH (admin)")
for kid, nama in ((order_id, "pesanan"), (nid_target, "notif-target"),
                  (nid_staf, "notif-staf"), (nid_guru, "notif-guru")):
    if kid:
        kol = "orders" if nama == "pesanan" else "notifications"
        catat("hapus %s uji" % nama, hapus(kol, admin, kid), 200)
if nama_uji:
    st, _ = kirim(STOR + "/" + urllib.parse.quote(nama_uji, safe=""), siswa, "DELETE")
    catat("hapus objek uji", st, 200)

print("\n%d/%d skenario sesuai harapan" % (sum(hasil), len(hasil)))