#!/bin/bash
# Tugas 11 - Script Otomasi Perusahaan (FoodGo)
# Skenario terpilih: BACKUP OTOMATIS TERJADWAL (cron + rsync) dengan retensi.
#
# Mode pemakaian:
#   ./provision.sh          -> provisioning (dijalankan saat "VM" menyala)
#   ./provision.sh backup   -> satu kali eksekusi backup (dipanggil oleh cron)

set -euo pipefail

# Semua path bisa di-override lewat environment variable (berguna untuk pengujian).
LOG_FILE="${LOG_FILE:-/opt/provision/provision.log}"
SOURCE_DIR="${SOURCE_DIR:-/data/penting}"
BACKUP_DIR="${BACKUP_DIR:-/data/backup}"
RETENTION="${RETENTION:-5}"                 # jumlah backup terbaru yang disimpan
CRON_SCHEDULE="${CRON_SCHEDULE:-* * * * *}" # tiap menit agar mudah didemokan
SCRIPT_PATH="$(readlink -f "$0")"

mkdir -p "$(dirname "$LOG_FILE")"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

run_backup() {
    if [ ! -d "$SOURCE_DIR" ]; then
        log "ERROR: folder sumber $SOURCE_DIR tidak ditemukan"
        exit 1
    fi
    mkdir -p "$BACKUP_DIR"
    local target="$BACKUP_DIR/backup-$(date +%Y%m%d-%H%M%S)"
    rsync -a "$SOURCE_DIR"/ "$target"/
    local jumlah
    jumlah=$(find "$target" -type f | wc -l)
    log "Backup selesai: $target ($jumlah file)"

    # Retensi: hapus backup lama, sisakan $RETENTION terbaru
    local lama
    # Urutkan berdasarkan nama (timestamp), bukan mtime: rsync -a mempertahankan mtime sumber
    lama=$(ls -1d "$BACKUP_DIR"/backup-* 2>/dev/null | sort -r | tail -n +"$((RETENTION + 1))" || true)
    if [ -n "$lama" ]; then
        echo "$lama" | while read -r d; do
            rm -rf "$d"
            log "Retensi: backup lama dihapus: $d"
        done
    fi
}

if [ "${1:-}" = "backup" ]; then
    run_backup
    exit 0
fi

# ---------------- Mode provisioning ----------------
log "Provisioning dimulai - simulasi VM baru menyala"

mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"

# Data awal perusahaan (simulasi data penting FoodGo)
if [ -z "$(ls -A "$SOURCE_DIR")" ]; then
    echo "id,menu,harga" > "$SOURCE_DIR/menu.csv"
    echo "1,Nasi Goreng,20000" >> "$SOURCE_DIR/menu.csv"
    echo "2,Soto Ayam,18000" >> "$SOURCE_DIR/menu.csv"
    : > "$SOURCE_DIR/transaksi.log"
    log "Data awal dibuat di $SOURCE_DIR"
fi

# Pasang jadwal cron
CRON_FILE="${CRON_FILE:-/etc/cron.d/foodgo-backup}"
{
    echo "SHELL=/bin/bash"
    echo "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    # Teruskan konfigurasi ke lingkungan cron (cron tidak mewarisi env container)
    echo "LOG_FILE=$LOG_FILE"
    echo "SOURCE_DIR=$SOURCE_DIR"
    echo "BACKUP_DIR=$BACKUP_DIR"
    echo "RETENTION=$RETENTION"
    # Log sudah ditulis oleh fungsi log() (tee); stdout dibuang agar tidak ganda, error tetap dicatat
    echo "$CRON_SCHEDULE root $SCRIPT_PATH backup >/dev/null 2>>$LOG_FILE"
    # Simulasi aplikasi yang terus menulis data baru, supaya tiap backup berbeda
    # (tanda % di crontab wajib di-escape dengan backslash)
    echo "* * * * * root echo \"\$(date '+\%F \%T') transaksi baru\" >> $SOURCE_DIR/transaksi.log"
} > "$CRON_FILE"
chmod 0644 "$CRON_FILE"
log "Jadwal cron terpasang: $CRON_SCHEDULE -> backup $SOURCE_DIR ke $BACKUP_DIR (retensi $RETENTION)"

# Backup pertama langsung dijalankan
run_backup

# Nyalakan daemon cron
if command -v cron >/dev/null 2>&1 && [ "${SKIP_CRON_START:-0}" != "1" ]; then
    cron
    log "Daemon cron aktif"
fi

log "Provisioning selesai"

# Jaga container tetap hidup agar bisa diamati
tail -f /dev/null