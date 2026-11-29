# Jurnal Proses — Tugas 10

## Diskusi dan Pertimbangan Arsitektur

### 1. Pemilihan Workload Distribution dan Load Balancing

- **Pertimbangan Jingga:** Penggunaan beberapa instance aplikasi identik dengan Nginx sebagai Load Balancer dinilai sesuai untuk menangani lonjakan permintaan pada TicketGo. Dengan pendekatan ini, request pengguna tidak hanya ditangani oleh satu server, tetapi dibagikan ke beberapa instance yang tersedia. Penggunaan Round Robin juga membantu membagi request secara bergantian.

- **Pertimbangan Sugi:** Penambahan jumlah instance dapat menjadi solusi ketika kapasitas pelayanan perlu ditingkatkan. Dengan menambahkan instance baru, sistem dapat membagi beban ke lebih banyak resource tanpa harus mengubah aplikasi utama.

- **Pertimbangan Salman:** Menurut Salman, penggunaan Load Balancer penting bukan hanya untuk membagi jumlah request, tetapi juga mengurangi ketergantungan sistem terhadap satu instance. Jika beberapa instance memiliki fungsi yang sama, beban dapat dibagi dan layanan memiliki alternatif ketika salah satu instance mengalami gangguan.

- **Kesimpulan:** Kelompok menggunakan pendekatan Horizontal Scaling yang dikombinasikan dengan Load Balancer karena dinilai lebih sesuai untuk menghadapi lonjakan permintaan secara bersamaan seperti kasus TicketGo.

### 2. Pertimbangan Horizontal Scaling dan Vertical Scaling

- **Pertimbangan Jingga:** Horizontal Scaling menjadi pilihan yang menarik karena kapasitas sistem dapat ditingkatkan dengan menambahkan instance aplikasi baru. Setiap instance menjalankan aplikasi yang sama dan menerima pembagian request melalui Nginx.

- **Pertimbangan Sugi:** Vertical Scaling tetap perlu dipertimbangkan sebagai alternatif karena kapasitas satu instance dapat ditingkatkan melalui penambahan CPU dan RAM. Oleh karena itu, dilakukan pengujian menggunakan satu instance dengan batas resource 2 CPU dan 1 GB RAM untuk dibandingkan dengan beberapa instance berukuran lebih kecil.

- **Pertimbangan Salman:** Berdasarkan hasil pengujian, Horizontal Scaling dengan tiga instance menyelesaikan 300 request dalam 1,12 detik, sedangkan empat instance membutuhkan 1,04 detik. Sementara itu, satu instance besar membutuhkan 1,93 detik. Salman menilai bahwa penambahan instance dari tiga menjadi empat belum menunjukkan peningkatan waktu yang signifikan. Namun, pembagian workload menjadi lebih merata dan Horizontal Scaling tidak bergantung pada satu instance saja.

- **Kesimpulan:** Kelompok lebih memilih Horizontal Scaling untuk lapisan aplikasi TicketGo karena distribusi workload lebih merata dan kapasitas dapat ditingkatkan dengan menambahkan instance. Vertical Scaling tetap menjadi alternatif ketika suatu komponen membutuhkan kapasitas lebih besar pada satu mesin.

## Hasil dan Pengamatan Pengujian

### 1. Setup Nginx dan Multi-instance

- Nginx dikonfigurasi menggunakan upstream bernama `app_backend` yang mengarah ke beberapa instance aplikasi.
- Setiap instance menggunakan `INSTANCE_ID` yang berbeda agar request yang diterima dapat diidentifikasi.
- Untuk pengujian awal digunakan tiga instance (`app1`, `app2`, dan `app3`).
- Selanjutnya ditambahkan `app4` untuk melakukan simulasi scale-up.
- Nginx menggunakan metode Round Robin untuk membagikan request ke backend yang tersedia.

**Kendala dan pengamatan:**

- Saat menjalankan Docker Compose muncul peringatan bahwa atribut `version` pada `docker-compose.yml` sudah obsolete dan akan diabaikan oleh Docker Compose versi yang digunakan.
- Peringatan tersebut tidak menghalangi container untuk berjalan.
- Pemeriksaan menggunakan `docker compose ps` menunjukkan bahwa tiga maupun empat instance aplikasi beserta Nginx berhasil berjalan.

### 2. Hasil Load Test Horizontal (3 Instance)

Pengujian dilakukan menggunakan 300 request dengan concurrency 30 melalui `load_test.py`.

| Instance | Jumlah request |
|---|---:|
| app1 | 100 |
| app2 | 100 |
| app3 | 100 |
| **Total** | **300** |

- Waktu penyelesaian: **1,12 detik**.
- Total request yang terhitung: **300**.
- Bukti: `bukti/bukti-horizontal-3-instance.png` dan `bukti/bukti-compose-ps-3-instance.png`.

**Pengamatan:**

Request berhasil dibagikan secara merata ke tiga instance. Setiap instance menangani 100 request, sehingga tidak seluruh permintaan bergantung pada satu server saja.

### 3. Hasil Setelah Scale-up (4 Instance)

Pengujian dilakukan kembali dengan 300 request dan concurrency 30 setelah menambahkan `app4` pada konfigurasi Docker Compose dan Nginx.

| Instance | Jumlah request |
|---|---:|
| app1 | 75 |
| app2 | 75 |
| app3 | 75 |
| app4 | 75 |
| **Total** | **300** |

- Waktu penyelesaian: **1,04 detik**.
- Total request yang terhitung: **300**.
- Bukti: `bukti/bukti-scale-up.png` dan `bukti/bukti-compose-ps-4-instance.png`.

**Pengamatan:**

Setelah satu instance tambahan dimasukkan, jumlah request yang ditangani masing-masing instance berkurang dari 100 menjadi 75. Hal ini menunjukkan bahwa penambahan instance dapat membagi workload ke lebih banyak resource.

Perbedaan waktu antara tiga dan empat instance hanya 0,08 detik. Oleh karena itu, hasil ini lebih kuat membuktikan distribusi workload daripada peningkatan performa yang signifikan.

### 4. Hasil Vertical Scaling (1 Instance Besar)

Pengujian Vertical Scaling menggunakan satu instance aplikasi dengan batas resource 2 CPU dan 1 GB RAM.

| Parameter | Hasil |
|---|---|
| Jumlah instance | 1 |
| Batas CPU | 2 CPU |
| Batas memori | 1 GB |
| Jumlah request | 300 |
| Concurrency | 30 |
| Distribusi | 300 request ke app1-vertical |
| Waktu penyelesaian | 1,93 detik |

- Bukti: `bukti/bukti-vertical-besar.png`.

**Pengamatan:**

Seluruh request berhasil terhitung pada satu instance, yaitu `app1-vertical`. Waktu penyelesaian mencapai 1,93 detik, lebih lama dibandingkan skenario Horizontal Scaling dengan tiga maupun empat instance.

Pada pengujian ini, satu instance dengan resource lebih besar belum mampu menyamai waktu penyelesaian beberapa instance yang bekerja secara bersamaan.

### 5. Uji Kegagalan Salah Satu Instance

Pengujian dilakukan dengan mematikan instance `app2` ketika konfigurasi empat instance sedang berjalan. Setelah itu, load test kembali dijalankan menggunakan 300 request dengan concurrency 30.

| Instance | Jumlah request |
|---|---:|
| app1 | 100 |
| app2 | 0 |
| app3 | 100 |
| app4 | 100 |
| **Total** | **300** |

- Instance yang dimatikan: `app2`.
- Jumlah request: 300.
- Concurrency: 30.
- Request berhasil dihitung: 300.
- Request gagal (`ERROR`): 0.
- Waktu penyelesaian: 4,88 detik.

**Pengamatan:**

Ketika `app2` dihentikan, Nginx tetap dapat meneruskan permintaan ke instance lain yang masih berjalan, yaitu `app1`, `app3`, dan `app4`. Masing-masing instance menangani 100 request dan tidak ditemukan request dengan status `ERROR` pada hasil load test. Setelah pengujian selesai, `app2` dijalankan kembali dan seluruh container berhasil kembali dalam kondisi berjalan.

**Analisis:**

Hasil pengujian menunjukkan bahwa penggunaan beberapa instance di belakang Load Balancer dapat membantu menjaga ketersediaan layanan ketika salah satu instance mengalami gangguan. Permintaan masih dapat dilayani oleh instance lainnya sehingga sistem tidak sepenuhnya bergantung pada satu server. Namun, waktu penyelesaian meningkat menjadi 4,88 detik dibandingkan pengujian normal empat instance yang membutuhkan 1,04 detik. Hal ini menunjukkan bahwa meskipun permintaan tetap berhasil dilayani, kegagalan salah satu instance dapat memengaruhi waktu pemrosesan.

*Catatan: Bagian ini dilengkapi setelah pengujian langsung dilakukan ketika salah satu instance dimatikan. Hasil tidak diisi berdasarkan asumsi.*

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 29 November 2026 | ChatGPT | Meminta masukan untuk memahami progres Tugas 10, mengevaluasi hasil eksperimen Horizontal dan Vertical Scaling, serta menentukan bagian jurnal yang masih perlu dilengkapi. | Memberikan penjelasan mengenai fungsi Load Balancer, perbedaan Horizontal dan Vertical Scaling, interpretasi hasil distribusi request, serta hal-hal yang perlu diperhatikan pada pengujian kegagalan instance. | Menggunakan saran sebagai bahan pertimbangan dalam mengevaluasi hasil pengujian kelompok. Angka dan hasil eksperimen dicocokkan kembali dengan screenshot yang tersedia sebelum dimasukkan ke jurnal. |
| 29 November 2026 | ChatGPT | Meminta bantuan mengidentifikasi poin-poin penting dalam penyusunan `README.md` Tugas 10, meliputi bukti distribusi beban, perbandingan *Horizontal Scaling* dan *Vertical Scaling*, serta keterbatasan simulasi dibandingkan *Auto-Scaling* cloud. | Membantu mengidentifikasi struktur analisis README, meliputi hasil distribusi request pada 3 dan 4 instance, perbandingan waktu pengujian, keunggulan *Horizontal Scaling*, serta komponen yang diperlukan untuk otomatisasi *Auto-Scaling*. | Menggunakan saran sebagai panduan penyusunan dokumentasi. Penjelasan, tabel hasil pengujian, angka distribusi request, analisis, dan kesimpulan disusun berdasarkan hasil eksperimen serta bukti pengujian kelompok. |