#!/bin/bash
set -e

# Pastikan berada di direktori proyek yang memiliki pyproject.toml
if [ ! -f "pyproject.toml" ]; then
    echo "Error: File pyproject.toml tidak ditemukan di direktori saat ini."
    exit 1
fi

PROJECT_NAME=$(basename "$PWD")
BACKUP_DIR="uv_project_backup_${PROJECT_NAME}_$(date +%Y%m%d_%H%M%S)"
ARCHIVE_NAME="${BACKUP_DIR}.tar.gz"

echo "Memulai backup proyek: $PROJECT_NAME..."
mkdir -p "$BACKUP_DIR"

# 1. Pastikan uv.lock sinkron dengan pyproject.toml
echo "Memastikan uv.lock ter-update..."
uv lock

# 2. Bersihkan cache uv yang tidak terpakai agar ukuran backup ramping
echo "Membersihkan cache uv yang tidak terpakai (uv cache prune)..."
uv cache prune

# Pastikan semua paket proyek ini tetap tersedia di cache setelah prune
uv sync --locked --no-install-project

# 3. Salin file proyek inti
cp pyproject.toml "$BACKUP_DIR/"
cp uv.lock "$BACKUP_DIR/"
[ -f ".python-version" ] && cp .python-version "$BACKUP_DIR/"

# 4. Salin direktori uv cache (berisi seluruh paket/wheel offline)
UV_CACHE_DIR=$(uv cache dir)
if [ -d "$UV_CACHE_DIR" ]; then
    echo "Menyalin uv cache dari $UV_CACHE_DIR..."
    cp -r "$UV_CACHE_DIR" "$BACKUP_DIR/uv_cache"
else
    echo "Peringatan: Direktori uv cache tidak ditemukan."
fi

# 5. Salin instalasi Python yang dikelola oleh uv (agar 100% tanpa internet)
UV_PYTHON_DIR=$(uv python dir)
if [ -d "$UV_PYTHON_DIR" ] && [ "$(ls -A "$UV_PYTHON_DIR")" ]; then
    echo "Menyalin instalasi Python dari $UV_PYTHON_DIR..."
    cp -r "$UV_PYTHON_DIR" "$BACKUP_DIR/uv_python"
fi

# 6. Kompres menjadi satu file arsip
echo "Mengompres hasil backup..."
tar -czf "$ARCHIVE_NAME" "$BACKUP_DIR"
rm -rf "$BACKUP_DIR"

BACKUP_SIZE=$(du -h "$ARCHIVE_NAME" | cut -f1)
echo "Backup selesai! File tersimpan sebagai: $ARCHIVE_NAME (Ukuran: $BACKUP_SIZE)"
