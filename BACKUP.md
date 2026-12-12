# BACKUP & RESTORE

Panduan mencadangkan data bot dan memulihkannya di VPS baru tanpa setup ulang.

## Apa yang dibackup

| Item | Isi | Wajib? |
| --- | --- | --- |
| `data/bot.sqlite` | Grup, rental, produk, order, pengaturan, blacklist | ✅ |
| `media/` | Foto produk | ✅ |
| `auth/` | Sesi WhatsApp (bisa dipakai ulang) | Opsional |
| `.env` | Konfigurasi & nomor owner | ✅ |
| `ecosystem.config.js` | Konfigurasi PM2 | ✅ |

`node_modules/`, `dist/`, dan `.git/` tidak perlu — dibangun ulang dari GitHub.

## Backup otomatis harian

1. Salin `scripts/backup.sh` ke VPS (otomatis ada setelah `git pull`).
2. Pasang sqlite3 agar snapshot DB konsisten:
   ```bash
   apt install -y sqlite3
   chmod +x /root/wa-rental-bot/scripts/backup.sh
   ```
3. Uji sekali:
   ```bash
   /root/wa-rental-bot/scripts/backup.sh
   ls -lh /root/backups/
   ```
4. Jadwalkan tiap hari pukul 03.00 WIB:
   ```bash
   crontab -e
   ```
   Tambahkan baris:
   ```
   0 3 * * * /root/wa-rental-bot/scripts/backup.sh >> /root/backups/backup.log 2>&1
   ```

Arsip lama otomatis dihapus; default simpan 7 arsip terakhir (`KEEP=7`).

## Unduh ke PC

```powershell
scp -P 16649 root@103.155.224.225:/root/backups/wa-backup-*.tar.gz C:\Users\Ridho\
```

Simpan juga salinan di Google Drive / flashdisk. Data di VPS bisa hilang total
setelah masa tenggang hosting berakhir.

## Restore di VPS baru

```bash
apt update && apt install -y git curl sqlite3
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt install -y nodejs
npm install -g pm2

cd /root
git clone https://github.com/Ridhodrajat/wa-rental-bot.git
cd wa-rental-bot
npm install && npm run build

# unggah arsip dari PC ke VPS baru lebih dulu:
# scp -P <port> C:\Users\Ridho\wa-backup-*.tar.gz root@<ip>:/root/

tar -xzf /root/wa-backup-*.tar.gz -C /root/wa-rental-bot
pm2 start ecosystem.config.js
pm2 save
pm2 logs wa-rental-bot --lines 50 --raw
```

Jika log menunjukkan `401` / `logged out`, sesi WhatsApp sudah tidak valid:

```bash
pm2 stop wa-rental-bot
cd /root/wa-rental-bot
rm -rf auth
node dist/index.js     # scan QR, tunggu "Bot siap", lalu Ctrl+C
pm2 start ecosystem.config.js && pm2 save
```

Data grup, produk, rental, dan order tetap aman karena tersimpan di `data/bot.sqlite`.

## Setelah pindah VPS

```bash
timedatectl set-timezone Asia/Jakarta
pm2 startup systemd    # jalankan baris yang dicetak
pm2 save
```
