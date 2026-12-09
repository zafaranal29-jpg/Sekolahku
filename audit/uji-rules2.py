"""Uji matriks izin Firestore lewat REST (tanpa mencetak token/password).

Akun admin tidak dipakai: password demo admin@sekolahku.id sudah tidak cocok
dengan README, jadi pengujian memakai guru (wali kelas XA), wali, dan siswa.
"""
import json
import re
import time
import urllib.error
import urllib.request

ROOT = "C:/flutter/sekolahku_revisi"
PROJ = "sekolahku-app-58bd0"
API = "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s"
FS = "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents" % PROJ


def baca(path):
    return open(ROOT + "/" + path, encoding="utf-8").read()


KEY = re.search(r"apiKey:\s*'([^']+)'", baca("lib/firebase_options.dart")).group(1)
PW = re.search(r"Sekolahku20\d\d", baca("README.md")).group(0)


def panggil(url, metode="GET", isi=None, token=None, ulang=3):
    data = json.dumps(isi).encode() if isi is not None else None
    for n in range(ulang):
        req = urllib.request.Request(url, data=data, method=metode)
        req.add_header("Content-Type", "application/json")
        if token:
            req.add_header("Authorization", "Bearer " + token)
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                teks = r.read().decode()
                return r.status, (json.loads(teks) if teks.strip().startswith(("{", "[")) else teks)
        except urllib.error.HTTPError as e:
            teks = e.read().decode()
            try:
                return e.code, json.loads(teks)
            except Exception:
                return e.code, teks
        except Exception:
            if n == ulang - 1:
                return 0, "jaringan"
            time.sleep(2)


def masuk(email):
    kode, j = panggil(API % ("signInWithPassword", KEY), "POST",
                      {"email": email, "password": PW, "returnSecureToken": True})
    if kode != 200:
        raise SystemExit("gagal masuk %s (%s)" % (email.split("@")[0], kode))
    return j["idToken"], j["localId"]


def dok(path, token):
    return panggil(FS + "/" + path, "GET", None, token)[0]


def tulis(path, isi, token, mask=None):
    url = FS + "/" + path + ("?updateMask.fieldPaths=" + mask if mask else "")
    return panggil(url, "PATCH", {"fields": isi}, token)[0]


def f(v):
    return {"stringValue": v}


def fb(v):
    return {"booleanValue": v}


tok_guru, uid_guru = masuk("guru@sekolahku.id")
tok_wali, uid_wali = masuk("bapak.undertaker@sekolahku.id")
tok_siswa, uid_siswa = masuk("siswa@sekolahku.id")
print("masuk: guru=%d… wali=%d… siswa=%d… (dipotong)" % (len(uid_guru), len(uid_wali), len(uid_siswa)))

kode, kls = panggil(FS + "/classes/XA", "GET", None, tok_guru)
wali_kelas_xa = kls["fields"].get("waliKelasUid", {}).get("stringValue", "") if kode == 200 else ""
print("classes/XA terbaca guru=%s, waliKelasUid==guru: %s" % (kode, wali_kelas_xa == uid_guru))

kode, daftar = panggil(FS + ":runQuery", "POST", {"structuredQuery": {
    "from": [{"collectionId": "students"}],
    "where": {"fieldFilter": {"field": {"fieldPath": "kelas"},
                              "op": "EQUAL", "value": {"stringValue": "XA"}}},
    "limit": 8}}, tok_guru)
print("query students kelas XA (guru): status=%s" % kode)
siswa = [(d["document"]["name"].split("/")[-1],
          d["document"]["fields"].get("kelas", {}).get("stringValue", ""))
         for d in daftar if isinstance(d, dict) and "document" in d]
print("siswa terbaca guru:", siswa)
anak = next((n for n, k in siswa if n == "2526001"), None)
lain = next((n for n, k in siswa if n != "2526001"), None)
print("NIS anak wali=%s | NIS lain=%s" % (anak, lain))

hasil = []


def uji(nama, harap, kode):
    hasil.append((nama, harap, kode, kode == harap))


uji("guru baca users/dirinya", 200, dok("users/" + uid_guru, tok_guru))
uji("guru baca users/wali", 403, dok("users/" + uid_wali, tok_guru))
uji("guru baca users/siswa-XA", 200, dok("users/" + uid_siswa, tok_guru))
uji("guru query SELURUH users", 403,
    panggil(FS + ":runQuery", "POST", {"structuredQuery": {
        "from": [{"collectionId": "users"}], "limit": 3}}, tok_guru)[0])
uji("wali baca users/dirinya", 200, dok("users/" + uid_wali, tok_wali))
uji("wali baca users/guru", 403, dok("users/" + uid_guru, tok_wali))
uji("siswa baca users/guru", 403, dok("users/" + uid_guru, tok_siswa))

uji("wali baca siswa anaknya", 200, dok("students/" + anak, tok_wali))
uji("wali baca siswa lain", 403, dok("students/" + lain, tok_wali))
uji("guru baca siswa kelas ajar", 200, dok("students/" + anak, tok_guru))

uji("wali baca tautannya", 200, dok("parent_links/%s__%s" % (anak, uid_wali), tok_wali))
# Nilai lama = Disetujui, jadi kalau rules salah mengizinkan pun isinya tidak berubah.
uji("wali PATCH tautannya sendiri", 403,
    tulis("parent_links/%s__%s" % (anak, uid_wali), {"status": f("Disetujui")}, tok_wali, "status"))
uji("guru wali kelas XA setujui tautan", 200,
    tulis("parent_links/%s__%s" % (anak, uid_wali), {"status": f("Disetujui")}, tok_guru, "status"))

# Pengajuan tautan dengan waliKelasUid = diri sendiri (celah lama) harus ditolak.
uji("wali ajukan tautan, waliKelasUid=dirinya", 403,
    tulis("parent_links/uji__%s" % uid_wali, {
        "parentUid": f(uid_wali), "parentName": f("Uji"),
        "studentName": f("Uji"), "kelas": f("XA"),
        "waliKelasUid": f(uid_wali), "status": f("Menunggu"),
    }, tok_wali))

# Eskalasi admin: akun auth baru mengaku email admin@sekolahku.id.
kode, baru = panggil(API % ("signUp", KEY), "POST", {
    "email": "uji.audit.%d@sekolahku.id" % int(time.time()),
    "password": "UjiAudit!2026", "returnSecureToken": True})
print("akun uji dibuat: %s" % kode)
if kode == 200:
    tok_baru, uid_baru = baru["idToken"], baru["localId"]
    uji("akun baru mengaku email admin+role admin", 403,
        tulis("users/" + uid_baru, {
            "uid": f(uid_baru), "email": f("admin@sekolahku.id"),
            "name": f("Uji"), "role": f("admin"), "active": fb(True),
        }, tok_baru))
    panggil(API % ("delete", KEY), "POST", {"idToken": tok_baru})
    print("akun uji dihapus lagi")

print()
print("%-42s %-6s %-6s %s" % ("UJI", "HARAP", "DAPAT", "HASIL"))
for n, h, k, ok in hasil:
    print("%-42s %-6s %-6s %s" % (n, h, k, "OK" if ok else "<< BEDA"))
print()
print("total %d uji, %d sesuai harapan" % (len(hasil), sum(1 for x in hasil if x[3])))
