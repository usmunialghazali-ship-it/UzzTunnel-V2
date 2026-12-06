#!/bin/bash
# Setup Widget for UzzTunnel-V2
# Jalankan sekali setelah clone: bash setup_widget.sh

set -e

echo "=== UzzTunnel-V2 Setup Widget ==="

# 1. Cek flutter
if ! command -v flutter &> /dev/null; then
  echo "Flutter belum terinstall!"
  exit 1
fi

# 2. Pub get
echo "[1/3] flutter pub get..."
flutter pub get

# 3. Buat folder assets kalau belum ada
echo "[2/3] Cek folder assets..."
mkdir -p assets

# 4. Cek android folder
echo "[3/3] Cek folder android..."
if [ ! -d "android" ]; then
  echo "Folder android tidak ditemukan!"
  exit 1
fi

echo "Setup selesai! Tinggal: flutter build apk --release"
