# Tugas 11 (Pekan 11) — Implementasi IaaS

**Materi terkait:** Infrastructure as a Service (IaaS).

## Studi Kasus

Sebuah perusahaan butuh **server Linux kustom** untuk menjalankan script otomasi internal (mis. backup rutin, pembersihan log, health check) dengan **biaya minimal**.

## Kenapa Docker, Bukan AWS/Azure Free Tier?

Materi IaaS biasanya diajarkan dengan provisioning VM sungguhan di AWS EC2/Azure Free Tier. Di kelas ini, kita **sengaja mengganti dengan Docker container** sebagai simulasi VM, supaya:
- Tidak ada risiko tidak sengaja kena biaya (VM cloud tetap bisa menagih walau "free tier" jika lupa dimatikan, kena data transfer, dsb).
- Tidak perlu kartu kredit/verifikasi identitas untuk daftar akun cloud.
- Semua bisa dikerjakan offline di laptop, kapan saja, tanpa kuota internet besar.

**Konsekuensi yang harus kalian sadari dan analisis** (bagian penting dari penilaian tugas ini): container Docker **bukan virtualisasi penuh** seperti VM sungguhan — container berbagi kernel dengan host, sedangkan VM (baik on-premise via VirtualBox maupun di cloud) punya kernel sendiri yang terisolasi penuh lewat hypervisor. Ini akan kalian bahas di bagian analisis.

## Tugas Kelompok

1. Buat `Dockerfile` yang mensimulasikan "VM Linux kustom" — mulai dari base image OS penuh (bukan `-slim`/`-alpine`), lalu install tools yang dibutuhkan skrip otomasi kalian (mis. `cron`, `rsync`, `curl`).
2. Tulis `provision.sh` — script Bash otomasi **perusahaan** yang benar-benar berguna, pilih salah satu skenario (atau buat versi kalian sendiri, jelaskan di README):
   - **Backup otomatis**: mem-backup sebuah folder ke folder lain terjadwal (pakai `cron`).
   - **Log rotation & cleanup**: menghapus/mengompres log lebih dari N hari.
   - **Health check**: mengecek periodik apakah sebuah service (mis. port tertentu) masih hidup, dan mencatat ke file log jika mati.
3. `Dockerfile` harus meng-copy `provision.sh` ke dalam image dan menjalankannya sebagai bagian dari startup container (simulasi: begitu "VM" menyala, otomasi langsung aktif — seperti *user data script* di EC2).
4. Buktikan otomasi benar-benar berjalan di dalam container (mis. tunjukkan file backup baru muncul, atau log rotation terjadi, atau health check mendeteksi service mati) — screenshot/log di `bukti/`.

## Cara Menjalankan

```bash
docker build -t foodgo-custom-vm .
docker run --rm -it foodgo-custom-vm
```

## Analisis yang Wajib Ditulis di `README.md`

1. Jelaskan mengapa skenario ini termasuk **IaaS** (bukan PaaS/SaaS) — kaitkan dengan siapa yang bertanggung jawab mengelola apa (OS, runtime, aplikasi) di model IaaS.
2. Jelaskan **perbedaan Docker container vs VM sungguhan** (isolasi kernel, overhead, use case mana yang lebih cocok untuk container vs VM) — dan kapan simulasi Docker ini **tidak cukup** merepresentasikan IaaS asli (mis. jika perusahaan butuh kernel Linux custom atau OS berbeda dari host).
3. Estimasi kasar: jika ini benar-benar di-deploy ke VM cloud (mis. AWS EC2 t2.micro Free Tier), instance seperti apa yang dibutuhkan dan berapa biayanya jika keluar dari batas free tier?

### Ringkasan Hasil

Semua pengujian dijalankan pada satu mesin (laptop Windows, Docker Desktop) dengan `RETENTION=3` dan jadwal cron tiap menit agar mudah didemokan.

| Komponen | Konfigurasi | Hasil |
| :--- | :--- | :--- |
| Build image | `ubuntu:22.04` + `cron`, `rsync`, `curl` | Selesai 10/10 langkah dalam ±165 detik |
| Provisioning saat boot | `provision.sh` sebagai `ENTRYPOINT` | Data awal dibuat, cron terpasang, backup pertama selesai, daemon cron aktif |
| Backup berkala | cron `* * * * *`, `rsync -a` | 1 backup per menit (15:54 – 15:58) |
| Retensi | `RETENTION=3` | Backup tertua terhapus otomatis mulai 15:56; tersisa 3 folder terbaru |
| Simulasi aplikasi | job cron penulis `transaksi.log` | 5 baris tercatat sampai 15:58 |

### Implementasi

#### Arsitektur

```
        docker run  (simulasi "VM menyala")
                  │
                  ▼  ENTRYPOINT ./provision.sh      (analog user data script EC2)
   ┌───────────────────────────────────────────────┐
   │ Container Ubuntu 22.04                        │
   │                                               │
   │  1. buat /data/penting + data awal            │
   │  2. pasang /etc/cron.d/foodgo-backup          │
   │  3. backup pertama (rsync)                    │
   │  4. nyalakan daemon cron                      │
   │                                               │
   │  cron tiap menit ──► provision.sh backup      │
   │       /data/penting ──rsync──► /data/backup/backup-<timestamp>
   │                         └─ hapus yang melebihi RETENTION
   │  log: /opt/provision/provision.log            │
   └───────────────────────────────────────────────┘
```

#### Komponen

| Berkas | Peran |
| :--- | :--- |
| `Dockerfile` | Base image `ubuntu:22.04` (OS penuh, bukan `-slim`/`-alpine`), memasang `cron`, `rsync`, `curl`, menyalin `provision.sh`, menghapus karakter CRLF dengan `sed`, dan menetapkan `ENTRYPOINT ["./provision.sh"]`. |
| `provision.sh` | Mode provisioning (tanpa argumen): membuat data awal, memasang cron, backup pertama, menyalakan cron, lalu menjaga container tetap hidup dengan `tail -f /dev/null`. Mode `backup`: satu kali backup dengan `rsync -a` ke `backup-YYYYMMDD-HHMMSS` lalu retensi. |
| `JURNAL.md` | Pemilihan skenario, kendala, bukti, dan log penggunaan AI. |
| `bukti/` | Screenshot dan log hasil eksekusi di Docker. |

Konfigurasi dapat diubah lewat *environment variable*:

| Variabel | Default | Fungsi |
| :--- | :--- | :--- |
| `SOURCE_DIR` | `/data/penting` | Folder sumber yang di-backup |
| `BACKUP_DIR` | `/data/backup` | Folder tujuan backup |
| `RETENTION` | `5` | Jumlah backup terbaru yang disimpan |
| `CRON_SCHEDULE` | `* * * * *` | Jadwal backup (mis. `0 2 * * *` untuk tiap pukul 02.00) |
| `LOG_FILE` | `/opt/provision/provision.log` | Lokasi log |

#### Cara Menjalankan

Prasyarat: Docker Desktop berstatus "Engine running" dan terminal berada di folder yang berisi `Dockerfile` serta `provision.sh`.

```bash
docker build -t foodgo-custom-vm .
docker run --rm -it --name foodgo-vm -e RETENTION=3 foodgo-custom-vm
```

Verifikasi dari terminal kedua (tunggu ±5 menit agar retensi terlihat):

```bash
docker exec foodgo-vm tail -n 20 /opt/provision/provision.log
docker exec foodgo-vm ls -la /data/backup
docker exec foodgo-vm cat /data/penting/transaksi.log
docker exec foodgo-vm cat /etc/cron.d/foodgo-backup
```

Hentikan dengan `Ctrl+C` atau `docker stop foodgo-vm`. Container otomatis terhapus karena memakai `--rm`.

### Bukti Otomasi Berjalan

#### 1. Build image

Dockerfile ter-build dari base OS penuh `ubuntu:22.04`, dan image `foodgo-custom-vm:latest` terbentuk.

![Hasil docker build](bukti/01-build.png)

#### 2. Provisioning saat container menyala

`provision.sh` berjalan otomatis sebagai `ENTRYPOINT` (container menyala pukul 15:53:36).

![Output docker run](bukti/02-run.png)

#### 3. Backup berkala dan retensi

| Waktu | Kejadian |
| :--- | :--- |
| 15:53:36 | Backup pertama saat boot (`backup-20261206-155336`) |
| 15:54:01 | Backup oleh cron (`155401`) |
| 15:55:02 | Backup oleh cron (`155502`) |
| 15:56:01 | Backup (`155601`) dan **retensi menghapus** `155336` |
| 15:57:01 | Backup (`155701`) dan **retensi menghapus** `155401` |
| 15:58:01 | Backup (`155801`) dan **retensi menghapus** `155502` |

Pada 15:58, folder `/data/backup` hanya berisi 3 backup terbaru (`155601`, `155701`, `155801`), sesuai `RETENTION=3`. File `transaksi.log` bertambah satu baris tiap menit, sehingga isi data terus berubah antar backup.

![Log, daftar backup, dan transaksi.log](bukti/03-log-backup.png)

#### 4. Jadwal cron terpasang

File `/etc/cron.d/foodgo-backup` memuat konfigurasi yang diteruskan ke lingkungan cron (`LOG_FILE`, `SOURCE_DIR`, `BACKUP_DIR`, `RETENTION=3`) dan dua job `* * * * *` (backup dan simulasi transaksi).

![Isi file cron](bukti/04-cron.png)


### Analisis No. 1 — Mengapa Skenario Ini Termasuk IaaS
Dalam model layanan *Infrastructure as a Service* (IaaS), tanggung jawab penyedia *cloud* terbatas pada pengelolaan infrastruktur fisik dan lapisan virtualisasi, meliputi server, jaringan, perangkat penyimpanan, serta *hypervisor*. Sebaliknya, **pelanggan memegang kendali sekaligus tanggung jawab penuh atas sistem operasi (OS), pembaruan keamanan (*patch*), konfigurasi sistem, *runtime*, utilitas pendukung, aplikasi, hingga data di dalamnya.**

Pada studi kasus FoodGo, seluruh pengaturan teknis di atas lapisan virtualisasi dikelola secara mandiri oleh tim—mulai dari pemilihan distribusi OS (Ubuntu 22.04), instalasi paket (`cron` dan `rsync`), penulisan serta penjadwalan skrip pencadangan otomatis, penerapan kebijakan retensi, hingga verifikasi hasil *backup*. Penyedia infrastruktur tidak mengintervensi konfigurasi internal tersebut.

| Model Layanan | Dikelola Penyedia *Cloud* | Dikelola Pelanggan | Contoh Layanan |
| :--- | :--- | :--- | :--- |
| **IaaS** | Perangkat keras fisik, jaringan, virtualisasi | Sistem operasi, *runtime*, aplikasi, data | AWS EC2, Azure Virtual Machines |
| **PaaS** | Infrastruktur fisik, virtualisasi, sistem operasi, *runtime* | Aplikasi dan data | Heroku, Google App Engine |
| **SaaS** | Seluruh lapisan infrastruktur, platform, hingga perangkat lunak aplikasi | Konfigurasi akun dan data pengguna | Google Drive, Gmail |

Berbeda dengan PaaS atau SaaS yang membatasi akses pengguna terhadap tingkat sistem operasi maupun penjadwalan *daemon* seperti `cron`, IaaS memberikan keleluasaan penuh untuk mengonfigurasi lingkungan server sesuai kebutuhan spesifik perusahaan. Dalam simulasi praktikum ini, `Dockerfile` merepresentasikan citra mesin virtual (*custom VM image*), sedangkan `provision.sh` berfungsi layaknya *user data script* yang mengeksekusi otomasi saat *instance* pertama kali dijalankan.

### Analisis No. 2 — Docker Container vs VM Sungguhan

| Aspek | Docker container | VM (VirtualBox / EC2) |
| :--- | :--- | :--- |
| Kernel | Berbagi kernel host | Kernel sendiri per VM |
| Isolasi | Level proses (namespace, cgroup), lebih tipis | Level hardware lewat hypervisor, lebih kuat |
| Overhead | Kecil: start dalam detik, image puluhan hingga ratusan MB | Besar: OS lengkap per VM, boot menit, ukuran GB |
| OS tamu | Harus kompatibel dengan kernel host | Bebas (Windows, BSD, Linux berbeda) |
| Cocok untuk | Microservice, CI/CD, aplikasi stateless, development | Beban kerja yang butuh isolasi kuat, OS berbeda, kernel kustom, multi-tenant |

**Kapan simulasi Docker ini tidak cukup merepresentasikan IaaS asli?**

- **Tidak ada boot dan init sungguhan.** Container tidak menjalankan `systemd`. Pada pengujian, daemon `cron` harus dinyalakan manual oleh `provision.sh` dan container dijaga hidup dengan `tail -f /dev/null`. Di VM asli, cron dikelola oleh init system.
- **Di Windows, "kernel host" sebenarnya kernel Linux milik WSL 2.** Container Linux tidak berjalan langsung di atas Windows, melainkan di atas kernel Linux dalam VM ringan WSL 2. Docker tetap bergantung pada virtualisasi di bawahnya, dan container tetap tidak punya kernel sendiri.
- **Kernel tidak bisa dikustomisasi.** Jika perusahaan butuh modul kernel khusus, parameter `sysctl` tertentu, atau versi kernel berbeda, container tidak bisa memenuhinya.
- **OS berbeda dari host** (mis. Windows Server di host Linux) tidak mungkin dengan container biasa.
- **Isolasi keamanan lebih lemah.** Celah pada kernel host berpotensi memengaruhi semua container.
- **Data tidak persisten secara default.** Dengan `--rm`, `/data/backup` hilang saat container berhenti, sehingga backup di dalam container yang sama tidak melindungi dari kegagalan mesin. Di produksi, backup harus ke volume atau penyimpanan terpisah (mis. EBS terpisah atau S3).
- **Aspek IaaS lain tidak tersimulasi:** jaringan virtual (VPC, security group), IP publik, penyimpanan blok, dan penagihan per jam.

### Analisis No. 3 — Estimasi Biaya di VM Cloud (AWS EC2)

Beban kerja ini sangat ringan (cron + rsync, beberapa MB data), sehingga cukup **t2.micro / t3.micro (1 vCPU, 1 GiB RAM)** dengan EBS gp3 sekitar 8–10 GB dan Ubuntu 22.04.

Estimasi kasar di luar free tier (harga on-demand sekitar, wilayah AS; wilayah lain seperti Singapura atau Jakarta berbeda dan harga dapat berubah, sehingga perlu dicek dengan *AWS Pricing Calculator*):

| Komponen | Perhitungan kasar | Per bulan |
| :--- | :--- | :--- |
| EC2 t2.micro on-demand | ±US$0,0116/jam × 730 jam | ±US$8,5 |
| EBS gp3 8 GB | ±US$0,08/GB-bulan | ±US$0,65 |
| Alamat IPv4 publik | US$0,005/jam × 730 jam | ±US$3,65 |
| **Total** | | **±US$12–13 (≈ Rp 200 ribu, kurs asumsi Rp16.000/US$)** |

**Catatan free tier,** akun AWS yang dibuat **sebelum 15 Juli 2025** memakai *Legacy Free Tier* (750 jam/bulan t2.micro atau t3.micro selama 12 bulan). Akun baru setelah tanggal itu mendapat kredit hingga US$200 (US$100 saat daftar dan hingga US$100 dari aktivitas) dengan masa berlaku terbatas, bukan 750 jam gratis. Setelah kredit atau masa gratis habis, tagihan mengikuti tabel di atas.

Biaya dapat ditekan dengan *Reserved Instance / Savings Plan*, atau dengan menyalakan instance hanya pada jam backup. Untuk menyimpan hasil backup, S3 (±US$0,023/GB-bulan) jauh lebih murah daripada menambah volume EBS.

Selain perhitungan dasar tersebut, terdapat beberapa detail pengelolaan biaya IaaS yang perlu diperhatikan pada skenario produksi:

- **Perbedaan tagihan saat *Stop* vs. *Terminate*:** Karena skrip backup FoodGo hanya aktif pada jam tertentu (misalnya 1 jam setiap malam), menyalakan VM selama 730 jam penuh membuang sebagian besar biaya compute. Jika instance di-**Stop** di luar jam backup, tagihan compute EC2 dan alamat IPv4 publik berhenti; perusahaan hanya membayar biaya penyimpanan EBS (±US$0,65/bulan). Sebaliknya, perintah **Terminate** menghapus instance beserta root volume secara permanen sehingga seluruh tagihan berhenti.
- **Pemanfaatan *Spot Instance*:** Karena proses penyalinan `rsync` bersifat *idempotent* (aman diulang apabila terhenti), pekerjaan backup terjadwal cocok dijalankan di atas *Spot Instance* yang memberikan diskon hingga 70–90% dari harga on-demand.
- **Potensi biaya tersembunyi (*hidden cost*):** Tagihan bulanan dapat membengkak apabila terdapat snapshot EBS lama yang tidak dibersihkan, volume EBS tambahan yang tertinggal saat instance di-terminate, alokasi Elastic IP yang tetap terpasang pada instance berstatus *stopped*, maupun biaya *data transfer* keluar (*egress*) jika hasil backup dikirim ke luar region AWS.

### Kesimpulan

Skenario backup otomatis berhasil dijalankan di dalam container Docker yang mensimulasikan VM Linux kustom. Image ter-build dari `ubuntu:22.04`, `provision.sh` berjalan otomatis saat container menyala, cron membuat backup tiap menit, dan retensi menyisakan 3 backup terbaru sesuai konfigurasi. Skenario ini termasuk IaaS karena seluruh lapisan di atas virtualisasi (OS, tool, script, dan data) dikelola sendiri oleh perusahaan. Namun container tidak memiliki kernel sendiri, tidak menjalankan init system penuh, dan tidak menyimulasikan jaringan serta penyimpanan cloud, sehingga untuk kebutuhan kernel kustom, OS berbeda, atau isolasi kuat, VM sungguhan tetap diperlukan. Jika di-deploy ke AWS, beban ini cukup ditangani instance kecil dengan biaya sekitar US$12–13 per bulan (24/7 di luar free tier), dan dapat ditekan lebih rendah dengan mematikan instance di luar jam backup serta menyimpan arsip ke S3.

### Struktur Submission

```
tugas-11-implementasi-iaas/
├── README.md      # Analisis IaaS + perbedaan Docker vs VM
├── JURNAL.md
├── Dockerfile
├── provision.sh
└── bukti/
    ├── 01-build.png
    ├── 02-run.png
    ├── 03-log-backup.png
    ├── 04-cron.png
    └── log-docker.txt
```

## Rubrik Penilaian (Tugas 11)

| Komponen | Bobot | Kriteria |
|---|---|---|
| `Dockerfile` valid & ter-build | 20% | Image berhasil dibangun dari base OS penuh |
| Script otomasi benar-benar berfungsi | 35% | Bukti nyata (log/screenshot) otomasi berjalan sesuai skenario dipilih |
| Analisis IaaS & keterbatasan simulasi Docker | 30% | Paham perbedaan container vs VM, bukan sekadar definisi |
| Proses & kontribusi kelompok | 15% | `JURNAL.md`, commit history |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya opsi skenario otomasi apa saja yang umum dipakai; **tidak boleh** meminta AI menuliskan isi `provision.sh` atau `Dockerfile` secara lengkap. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- `JURNAL.md` wajib menjelaskan fungsi tiap bagian `provision.sh` yang kalian tulis, termasuk apa yang terjadi jika salah satu baris dihapus (coba sendiri dan catat hasilnya).
