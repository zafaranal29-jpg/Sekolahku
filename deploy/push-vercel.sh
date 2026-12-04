#!/usr/bin/env bash
# Build web release, lalu commit HANYA hasil build + vercel.json, lalu push.
# Vercel tidak punya Flutter SDK, jadi yang di-deploy adalah build/web yang
# ikut di-commit (bukan dikompilasi di sisi Vercel).
#
# Pakai:  bash deploy/push-vercel.sh
set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> flutter build web --release"
flutter build web --release

echo "==> commit hasil build"
# `-f` wajib: /build/ ada di .gitignore, jadi harus dipaksa.
git add -f build/web vercel.json
if git diff --cached --quiet; then
  echo "Tidak ada perubahan build. Selesai (tidak ada yang di-push)."
  exit 0
fi
git commit -m "deploy(web): build $(date '+%Y-%m-%d %H:%M')"

echo "==> push ke origin $(git rev-parse --abbrev-ref HEAD)"
git push origin HEAD

echo "==> selesai. Cek tab Deployments di dashboard Vercel (± 30 detik)."
