"""Uji aturan koleksi reset_requests (antrean reset kata sandi admin).

Tidak mencetak token/password. Data uji dihapus lagi oleh admin.
"""
import json, re, time, urllib.request, urllib.error
import os

# Sandi tidak disimpan di repo (publik): ekspor SEKOLAHKU_PASS sebelum menjalankan.
SANDI_ADMIN = os.environ.get("SEKOLAHKU_PASS")
if not SANDI_ADMIN:
    raise SystemExit("Setel dulu: export SEKOLAHKU_PASS=<sandi admin>")

AKAR = r"C:\flutter\sekolahku_revisi"
KUNCI = re.search(r"apiKey:\s*'([^']+)'",
                  open(AKAR + r"\lib\firebase_options.dart", encoding="utf-8").read()).group(1)
PW = re.search(r"Password semua akun: `([^`]+)`",
               open(AKAR + r"\README.md", encoding="utf-8").read()).group(1)
BASE = ("https://firestore.googleapis.com/v1/projects/sekolahku-app-58bd0/"
        "databases/(default)/documents")
hasil = []


def catat(nama, dapat, harap):
    ok = dapat == harap
    hasil.append(ok)
    print("  %s %-48s dapat %s · harap %s" % ("LULUS" if ok else "GAGAL", nama, dapat, harap))


def masuk(email, pw):
    req = urllib.request.Request(
        "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + KUNCI,
        data=json.dumps({"email": email, "password": pw, "returnSecureToken": True}).encode(),
        headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        d = json.load(r)
        return d["idToken"], d["localId"]


def kirim(url, tok=None, metode="GET", isi=None):
    h = {"Content-Type": "application/json"}
    if tok:
        h["Authorization"] = "Bearer " + tok
    req = urllib.request.Request(url, method=metode, headers=h,
                                 data=json.dumps(isi).encode() if isi is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            txt = r.read()
            return r.status, (json.loads(txt) if txt else {})
    except urllib.error.HTTPError as e:
        return e.code, {}


def s(v):
    return {"stringValue": v}


def dok(email=None, ekstra=None, status="Menunggu"):
    f = {"email": s(email or "uji.reset@sekolahku.id"),
         "status": s(status),
         "createdAt": s(time.strftime("%Y-%m-%dT%H:%M:%S"))}
    if ekstra:
        f.update(ekstra)
    return {"fields": f}


print("RESET REQUESTS")
st, j = kirim(BASE + "/reset_requests", None, "POST", dok())
aid = j.get("name", "").split("/")[-1] if st == 200 else None
catat("anonim boleh mengirim permintaan reset", st, 200)
catat("anonim tidak boleh membaca antrean", kirim(BASE + "/reset_requests?pageSize=5")[0], 403)
catat("email tanpa @ ditolak",
      kirim(BASE + "/reset_requests", None, "POST", dok(email="bukanemail"))[0], 403)
catat("field tambahan ditolak",
      kirim(BASE + "/reset_requests", None, "POST",
            dok(ekstra={"role": s("admin")}))[0], 403)
catat("status selain Menunggu ditolak",
      kirim(BASE + "/reset_requests", None, "POST", dok(status="Selesai"))[0], 403)

admin, _ = masuk("admin@sekolahku.id", SANDI_ADMIN)
guru, _ = masuk("guru@sekolahku.id", PW)
siswa, _ = masuk("siswa@sekolahku.id", PW)
catat("admin boleh membaca antrean", kirim(BASE + "/reset_requests?pageSize=5", admin)[0], 200)
catat("guru tidak boleh membaca antrean",
      kirim(BASE + "/reset_requests?pageSize=5", guru)[0], 403)
catat("siswa tidak boleh membaca antrean",
      kirim(BASE + "/reset_requests?pageSize=5", siswa)[0], 403)

if aid:
    url = BASE + "/reset_requests/" + aid
    mask = "?updateMask.fieldPaths=status&updateMask.fieldPaths=handledBy&updateMask.fieldPaths=at"
    st, _ = kirim(url + mask, admin, "PATCH",
                  {"fields": {"status": s("Selesai"), "handledBy": s("Uji"),
                              "at": s(time.strftime("%Y-%m-%dT%H:%M:%S"))}})
    catat("admin menandai selesai", st, 200)
    catat("siswa tidak boleh menandai selesai",
          kirim(url + "?updateMask.fieldPaths=status", siswa, "PATCH",
                {"fields": {"status": s("Menunggu")}})[0], 403)
    catat("admin menghapus permintaan", kirim(url, admin, "DELETE")[0], 200)

print("\n%d/%d skenario sesuai harapan" % (sum(hasil), len(hasil)))