# Jurnal Proses — Tugas 11

## Pemilihan skenario otomasi
- Skenario dipilih & alasan: **Backup otomatis terjadwal** (`cron` + `rsync`) dengan retensi. Alasannya:
  - Hasilnya mudah dibuktikan secara visual: folder backup baru muncul dan backup lama terhapus otomatis.
  - Relevan untuk perusahaan (FoodGo) karena melindungi data penting seperti menu dan transaksi.
  - Memakai tool standar Linux (`cron`, `rsync`) yang cocok dengan konsep "VM kustom" pada model IaaS.
- Rancangan singkat: `provision.sh` dijalankan sebagai `ENTRYPOINT` saat container menyala (analog *user data script* EC2). Script membuat data awal, memasang jadwal cron, menjalankan backup pertama, lalu menyalakan daemon cron. Backup disimpan ke `/data/backup/backup-YYYYMMDD-HHMMSS`, dan hanya `RETENTION` backup terbaru yang dipertahankan.

## Kendala saat build/run

| No | Kendala | Penyebab | Solusi |
| :--- | :--- | :--- | :--- |
| 1 | `docker build` gagal terhubung ke Docker API (`dockerDesktopLinuxEngine`) | Docker Desktop belum berjalan | Membuka Docker Desktop, menunggu status "Engine running", memeriksa dengan `docker info` |
| 2 | `docker build` gagal: `open Dockerfile: no such file or directory` | Terminal berada di folder yang salah | Pindah ke folder `tugas-11-implementasi-iaas` dengan `cd`, lalu cek isi folder dengan `dir` |
| 3 | Log backup tercatat ganda | Fungsi `log()` sudah menulis ke file lewat `tee -a`, sedangkan cron juga mengalihkan stdout ke file yang sama | stdout cron dibuang ke `/dev/null`, hanya stderr yang dialihkan ke log |
| 4 | Job simulasi transaksi tidak menulis apa pun | Tanda `%` di `crontab` dianggap karakter newline | Di-escape menjadi `\%` |
| 5 | Nilai `RETENTION` tidak terbaca oleh cron | Cron tidak mewarisi environment container | Konfigurasi (`LOG_FILE`, `SOURCE_DIR`, `BACKUP_DIR`, `RETENTION`) ditulis di bagian atas `/etc/cron.d/foodgo-backup` |
| 6 | Retensi menghapus backup terbaru, bukan yang terlama | `ls -t` mengurutkan berdasarkan waktu modifikasi, padahal `rsync -a` mempertahankan waktu modifikasi folder sumber sehingga semua backup berwaktu sama | Mengurutkan berdasarkan nama folder (timestamp) dengan `sort -r` |
| 7 | Risiko script gagal jalan di Linux jika file dibuat di Windows | Akhiran baris CRLF | `sed -i 's/\r$//'` pada `Dockerfile` |

Kendala nomor 3–6 ditemukan saat pengujian awal script, lalu diperbaiki sebelum pengujian akhir di Docker.

## Bukti otomasi berjalan
- Ringkasan hasil (detail lengkap di folder bukti/):
  - `docker build` selesai 10/10 langkah (±165 detik) dari `ubuntu:22.04`, image `foodgo-custom-vm:latest` terbentuk.
  - `docker run --rm -it --name foodgo-vm -e RETENTION=3 foodgo-custom-vm` dijalankan pada 6 Desember 2026, container menyala pukul 15:53:36. Backup pertama langsung dibuat saat boot.
  - Cron membuat backup baru tiap menit (15:54, 15:55, 15:56, 15:57, 15:58).
  - Mulai 15:56 backup tertua dihapus otomatis (`155336`, lalu `155401`, lalu `155502`). Pada 15:58, `/data/backup` hanya berisi 3 folder terbaru: `155601`, `155701`, `155801`.
  - `transaksi.log` bertambah satu baris tiap menit, dan isi file `/etc/cron.d/foodgo-backup` terbaca di dalam container.
- Daftar bukti: `01-build.png`, `02-run.png`, `03-log-backup.png`, `04-cron.png`, dan `log-docker.txt`. Semuanya berasal dari eksekusi di Docker Desktop (Windows).

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 6 Desember 2026 | ChatGPT | Meminta bantuan menganalisis tugas mengenai implementasi IaaS menggunakan Docker sebagai simulasi VM Linux, meliputi pembuatan Dockerfile, script provisioning otomatis, backup berkala menggunakan cron, serta perbandingan container dengan VM. | Membantu menjelaskan konsep IaaS, tahapan provisioning, fungsi Dockerfile dan script otomatisasi, mekanisme backup berkala, retensi backup, serta keterbatasan simulasi Docker dibandingkan VM pada infrastruktur cloud sebenarnya. | Menggunakan saran AI sebagai referensi penyusunan README. Penjelasan, konfigurasi Dockerfile, script provisioning, pengaturan cron, hasil pengujian backup, dan bukti implementasi disesuaikan dengan praktik serta hasil pengujian kelompok. |
| 6 Des 2026 | Gemini | "Jelaskan definisi dasar IaaS menurut NIST dan pembagian tanggung jawab (*Shared Responsibility*) dibandingkan PaaS dan SaaS." | Pada IaaS, penyedia mengelola perangkat keras fisik, jaringan, dan *hypervisor*, sedangkan pengguna memegang kendali penuh atas OS, *patch*, *runtime*, utilitas, aplikasi, dan data. | Disusun ulang menjadi narasi dan tabel perbandingan pada **Analisis No. 1** untuk menjelaskan alasan mengapa kustomisasi OS Ubuntu, instalasi paket (`cron`, `rsync`), dan penjadwalan skrip di FoodGo tergolong IaaS. |
| 6 Des 2026 | Gemini | "Apa saja komponen sumber daya utama dalam IaaS dan bagaimana mekanisme otomasi konfigurasi saat VM baru pertama kali menyala?" | Sumber daya IaaS mencakup tiga pilar (*Compute*, *Storage* [Block/File/Object], dan *Networking*), serta memanfaatkan *custom VM image* dan *user data script* untuk menjalankan inisialisasi otomatis saat *boot*. | Digunakan sebagai dasar konsep arsitektur untuk memetakan peran berkas proyek yang dibuat kelompok: `Dockerfile` sebagai citra VM (*custom image*) dan `provision.sh` sebagai *user data script*. |
| 6 Des 2026 | Gemini | "Apa perbedaan teknis antara virtualisasi penuh (VM) dengan *container* Docker, dan kapan simulasi Docker tidak cukup mewakili IaaS asli?" | VM berjalan di atas *hypervisor* dengan kernel independen, sedangkan *container* berbagi kernel *host* (di Windows memakai kernel VM ringan WSL 2), tidak menjalankan `systemd`, dan penyimpanannya bersifat sementara (*ephemeral*). | Diolah menjadi tabel perbandingan dan daftar batasan simulasi pada **Analisis No. 2**, dikaitkan langsung dengan pengalaman teknis kelompok saat menyalakan `cron` secara manual serta risiko hilangnya data akibat flag `--rm`. |
| 6 Des 2026 | Gemini | "Bagaimana konsep penagihan *pay-as-you-go* pada IaaS dan komponen biaya apa saja yang perlu dihitung untuk deployment ke AWS EC2?" | Penagihan IaaS dihitung berdasarkan pemakaian aktual yang meliputi tarif komputasi *instance* per jam (`t2.micro`/`t3.micro`), penyimpanan EBS per GB, biaya alamat IPv4 publik, serta ketentuan baru AWS Free Tier (batas 15 Juli 2025). | Diterapkan untuk menyusun rincian perhitungan estimasi biaya bulanan dan konversi kurs pada **Analisis No. 3** sesuai spesifikasi beban kerja backup FoodGo. |
| 7 Des 2026 | Gemini | "Apa perbedaan dampak tagihan antara status Stop dan Terminate pada AWS EC2, serta komponen biaya tersembunyi apa saja yang sering muncul pada skenario backup terjadwal?" | Status *Stop* menghentikan tagihan *compute* dan IP publik tetapi tetap menagih *volume* EBS, sedangkan *Terminate* menghapus *instance* beserta *root disk*. Beban kerja terjadwal juga cocok memakai *Spot Instance*, namun perlu mewaspadai biaya *snapshot* menumpuk, *volume* tak terhapus, dan *egress traffic*. | Digunakan sebagai referensi teknis setelah mengaudit ulang draf estimasi biaya kelompok yang sebelumnya hanya menghitung skenario nyala 24/7. Poin efisiensi *Stop* vs. *Terminate*, opsi *Spot Instance* untuk `rsync`, serta mitigasi *hidden cost* dirumuskan mandiri ke dalam **Analisis No. 3** dan diselaraskan pada **Kesimpulan** di `README.md`. |