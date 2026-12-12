#!/usr/bin/env bash
# Backup harian data bot (DB, media, sesi WhatsApp, .env, konfigurasi PM2).
# Aman dijalankan saat bot hidup: DB disalin konsisten lewat `sqlite3 .backup`
# bila tersedia. Tanpa sqlite3, file DB disalin apa adanya (termasuk WAL).

set -euo pipefail

APP_DIR="${APP_DIR:-/root/wa-rental-bot}"
DEST="${DEST:-/root/backups}"
KEEP="${KEEP:-7}"          # jumlah arsip terakhir yang disimpan
STAMP="$(date +%F)"

cd "$APP_DIR"
mkdir -p "$DEST"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- Database (prioritas: snapshot konsisten) ---
mkdir -p "$TMP/data"
if command -v sqlite3 >/dev/null 2>&1; then
  sqlite3 data/bot.sqlite ".backup '$TMP/data/bot.sqlite'"
else
  echo "PERINGATAN: sqlite3 tidak terpasang, menyalin file DB apa adanya."
  cp -a data/bot.sqlite* "$TMP/data/" 2>/dev/null || true
fi

# --- Konfigurasi & aset ---
cp -a .env "$TMP/.env" 2>/dev/null || echo "PERINGATAN: .env tidak ditemukan"
cp -a ecosystem.config.js "$TMP/" 2>/dev/null || true
cp -a media "$TMP/media" 2>/dev/null || true
cp -a auth "$TMP/auth" 2>/dev/null || true

# --- Arsipkan ---
ARCHIVE="$DEST/wa-backup-$STAMP.tar.gz"
tar -czf "$ARCHIVE" -C "$TMP" .

# --- Rotasi: simpan hanya KEEP arsip terbaru ---
ls -1t "$DEST"/wa-backup-*.tar.gz 2>/dev/null \
  | tail -n +$((KEEP + 1)) \
  | xargs -r rm -f

SIZE="$(du -h "$ARCHIVE" | cut -f1)"
echo "OK $(date '+%F %T') -> $ARCHIVE ($SIZE)"
