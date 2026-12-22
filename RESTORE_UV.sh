#!/bin/bash
set -e

if [ -z "$1" ]; then
    echo "Penggunaan: ./RESTORE_UV.sh <nama_file_backup.tar.gz>"
    exit 1
fi

ARCHIVE_FILE="$1"

if [ ! -f "$ARCHIVE_FILE" ]; then
    echo "Error: File $ARCHIVE_FILE tidak ditemukan."
    exit 1
fi

if ! command -v uv &> /dev/null; then
    echo "Error: 'uv' belum terinstal. Instal dengan: curl -LsSf https://astral.sh | sh"
    exit 1
fi

# Gunakan folder sementara di direktori saat ini (hard disk), bukan /tmp (RAM)
TEMP_DIR="./.tmp_uv_restore_$$"
trap 'rm -rf "$TEMP_DIR"' EXIT

echo "Mengekstrak arsip backup ke penyimpanan lokal..."
mkdir -p "$TEMP_DIR"
tar -xzf "$ARCHIVE_FILE" -C "$TEMP_DIR"
BACKUP_DIR=$(find "$TEMP_DIR" -mindepth 1 -maxdepth 1 -type d)

# 1. Kembalikan file proyek jika belum ada di direktori saat ini
cp -n "$BACKUP_DIR/pyproject.toml" . 2>/dev/null || true
cp -n "$BACKUP_DIR/uv.lock" . 2>/dev/null || true
[ -f "$BACKUP_DIR/.python-version" ] && cp -n "$BACKUP_DIR/.python-version" . 2>/dev/null || true

# 2. Pindahkan instalasi Python uv jika ikut dibackup (menggunakan mv agar tidak memakan ruang ganda)
if [ -d "$BACKUP_DIR/uv_python" ]; then
    TARGET_PYTHON_DIR=$(uv python dir)
    mkdir -p "$TARGET_PYTHON_DIR"
    echo "Memulihkan instalasi Python ke $TARGET_PYTHON_DIR..."
    cp -rn "$BACKUP_DIR/uv_python/"* "$TARGET_PYTHON_DIR/" 2>/dev/null || true
fi

# 3. Pindahkan uv cache ke direktori cache sistem baru
if [ -d "$BACKUP_DIR/uv_cache" ]; then
    TARGET_CACHE_DIR=$(uv cache dir)
    mkdir -p "$TARGET_CACHE_DIR"
    echo "Memulihkan uv cache ke $TARGET_CACHE_DIR..."
    cp -rn "$BACKUP_DIR/uv_cache/"* "$TARGET_CACHE_DIR/" 2>/dev/null || true
fi

# 4. Sinkronisasi seluruh library secara offline tanpa mem-build kode proyek
echo "Membangun ulang .venv secara offline menggunakan uv sync..."
uv sync --offline --no-install-project

echo "Restore selesai! Virtual environment siap digunakan."
