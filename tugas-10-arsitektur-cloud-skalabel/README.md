# Tugas 10 (Pekan 10) — Arsitektur Cloud yang Skalabel

**Materi terkait:** Workload Distribution, Resource Pooling, Dynamic/Horizontal/Vertical Scalability, Load Balancing.

## Studi Kasus

Situs web tiket konser "TicketGo" **mogok total** karena tidak mampu menangani lonjakan **1 juta pengguna dalam 1 menit** saat penjualan tiket dibuka (fenomena *thundering herd*). Server tunggal mereka kehabisan koneksi dan CPU 100% dalam hitungan detik.

## Tugas Kelompok

Simulasikan (di laptop, memakai Docker Compose) sebuah arsitektur dengan **Load Balancer** di depan **beberapa instance aplikasi identik**, lalu buktikan dengan load test sederhana bahwa distribusi beban benar-benar terjadi.

### Yang Sudah Disediakan

- `app/app.py` — skeleton server HTTP super sederhana yang mengembalikan ID instance-nya sendiri (supaya kalian bisa melihat request mana ditangani instance mana).
- `nginx/nginx.conf` — skeleton konfigurasi Nginx sebagai Load Balancer, dengan 3 backend (`app1`, `app2`, `app3`).
- `docker-compose.yml` — skeleton yang menjalankan 3 instance `app` + 1 `nginx` sebagai LB.
- `load_test.py` — skeleton script pengirim request konkuren untuk menguji distribusi beban.

### Langkah Kerja

1. Lengkapi `# TODO` di `app/app.py` (kembalikan `INSTANCE_ID` dari environment variable di response).
2. Lengkapi `# TODO` di `nginx/nginx.conf` (buat `upstream` block berisi 3 backend, gunakan di `proxy_pass`).
3. Jalankan:
   ```bash
   docker compose up --build
   ```
4. Lengkapi `load_test.py` untuk mengirim **N request konkuren** (mis. 300 request, 30 thread) ke `http://localhost:8080/`, lalu hitung berapa kali masing-masing instance (`app1`/`app2`/`app3`) menangani request — buktikan beban **terdistribusi**, bukan selalu ke satu instance saja.
5. **Simulasikan scale-up manual**: tambah 1 instance lagi (`app4`) di `docker-compose.yml` + `nginx.conf`, restart, ulangi load test, bandingkan distribusi beban.
6. **Simulasikan Vertical Scaling** untuk perbandingan: jalankan **1 instance saja** tapi beri batas resource lebih besar (`docker run --cpus=2 --memory=1g ...` atau field `deploy.resources` di compose), lakukan load test yang sama, catat latensi/kegagalan dibanding skenario horizontal 3 instance.

## Analisis yang Wajib Ditulis di `README.md`

1. Bukti distribusi beban (angka request per instance) dari load test horizontal.
2. Perbandingan hasil **Horizontal Scaling (3-4 instance kecil)** vs **Vertical Scaling (1 instance besar)** — mana yang lebih tangguh untuk skenario *thundering herd* seperti TicketGo, dan kenapa.
3. Jelaskan **keterbatasan simulasi ini** dibanding *auto-scaling* cloud sungguhan (mis. AWS Auto Scaling Group): di sini kalian menambah instance **manual**, sedangkan cloud asli menambah/mengurangi instance **otomatis berdasarkan metrik** (CPU, jumlah request) tanpa campur tangan manusia. Jelaskan komponen apa yang dibutuhkan agar proses manual kalian bisa jadi otomatis (mis. metric collector + auto-scaler + health check).

## Jawaban

Semua pengujian memakai **300 request dengan concurrency 30** melalui `load_test.py`, dijalankan pada satu mesin yang sama (laptop Windows, Docker Desktop).

| Skenario | Konfigurasi | Waktu selesai (2 percobaan) | Request sukses | Distribusi |
| :--- | :--- | :--- | :--- | :--- |
| Horizontal | 3 instance + Nginx | 1,12 dan 0,94 detik | 300 / 300 | 100 / 100 / 100 |
| Horizontal | 4 instance + Nginx | 1,04 dan 0,95 detik | 300 / 300 | 75 / 75 / 75 / 75 |
| Vertical | 1 instance besar (2 CPU, 1 GB) | 1,93 detik | 300 / 300 | 300 ke `app1-vertical` |

### Implementasi

#### Arsitektur

```
        Klien (load_test.py, 30 thread konkuren)
                         │
                         ▼  http://localhost:8080
              ┌─────────────────────────┐
              │  Nginx (Load Balancer)  │   round-robin
              └──┬─────┬─────┬─────┬────┘
                 ▼     ▼     ▼     ▼
              app1   app2   app3   app4   (identik, port 8000)
```

Pada skenario vertical, Nginx yang sama meneruskan semua request ke satu container (`app1-vertical`) yang dibatasi resource-nya.

#### Komponen

| Berkas | Peran |
| :--- | :--- |
| `app/app.py` | Server HTTP (`ThreadingHTTPServer`) yang mengembalikan `INSTANCE_ID` dari *environment variable*. Setiap request disimulasikan memakan 0,05 detik (`time.sleep`). |
| `app/Dockerfile` | Image `python:3.12-slim` yang menjalankan `app.py`. |
| `nginx/nginx.conf` | `upstream app_backend` berisi `app1`–`app4` dan `proxy_pass http://app_backend`. Tanpa direktif algoritma khusus, sehingga memakai **round-robin** bawaan. |
| `docker-compose.yml` | Menjalankan `app1`–`app4` dan `nginx` (port host `8080`). Untuk baseline 3 instance, `app4` di-comment di compose dan di `nginx.conf`. |
| `docker-compose.vertical.yml` | Satu container `app1-vertical` dengan batas resource dari variabel `VCPUS` dan `VMEM`, ditambah Nginx. |
| `nginx/nginx.vertical.conf` | Upstream hanya berisi `app1-vertical`. |
| `load_test.py` | Mengirim 300 request (batch 30 thread), mengekstrak instance ID dari response, dan menghitung distribusinya dengan `Counter` yang dilindungi `threading.Lock`. |

#### Cara Menjalankan

Horizontal:

```bash
docker compose up --build -d
python load_test.py
```

Vertical (contoh 2 CPU, 1 GB). Hentikan stack horizontal lebih dulu karena port `8080` sama:

```bash
docker compose down
VCPUS=2 VMEM=1g docker compose -f docker-compose.vertical.yml up --build -d
python load_test.py
docker compose -f docker-compose.vertical.yml down
```

Di PowerShell, atur variabel dengan `$env:VCPUS="2"; $env:VMEM="1g"` sebelum perintah `docker compose`.

### Analisis No. 1 — Bukti Distribusi Beban (Horizontal Scaling)

| Instance | 3 instance | 4 instance |
| :--- | :--- | :--- |
| `app1` | 100 | 75 |
| `app2` | 100 | 75 |
| `app3` | 100 | 75 |
| `app4` | — | 75 |
| **Total** | **300** | **300** |

Pada kedua konfigurasi, pembagian beban rata sempurna dan tidak ada request yang gagal. Ini sesuai dengan algoritma *round-robin* Nginx: 300 request dibagi bergiliran ke 3 atau 4 backend. Uji manual dengan `curl` juga menunjukkan urutan `app1`, `app2`, `app3` secara bergantian.

**Baseline 3 instance**

![Container 3 instance berjalan](bukti/bukti-compose-ps-3-instance.png)

![Load test 3 instance](bukti/bukti-horizontal-3-instance.png)

**Scale-up manual ke 4 instance**

`app4` ditambahkan di `docker-compose.yml` (service dan `depends_on`) dan di `upstream` pada `nginx.conf`, lalu stack dijalankan ulang. Beban per instance turun dari 100 menjadi 75 request tanpa perubahan kode aplikasi. Inilah inti *horizontal scalability*: kapasitas ditambah dengan menambah salinan instance identik di belakang Load Balancer.

![Container 4 instance berjalan](bukti/bukti-compose-ps-4-instance.png)

![Load test 4 instance](bukti/bukti-scale-up.png)

**Catatan tentang waktu:** waktu selesai 3 instance (1,12) dan 4 instance (1,04) hampir sama dan selisihnya masih dalam rentang variasi antar percobaan. Jadi simulasi ini **membuktikan distribusi beban, bukan percepatan** dari 3 ke 4 instance. Penyebabnya diduga beban per request terlalu ringan (`sleep(0.05)`), sehingga tiga instance sudah cukup dan bagian lain (pembuatan thread klien, satu worker Nginx) menjadi pembatas. Untuk melihat percepatan yang jelas, beban tiap request perlu dibuat lebih berat.

### Analisis No. 2 — Horizontal vs Vertical Scaling

| Skenario | Waktu selesai | Request sukses | Throughput (≈ req/s) |
| :--- | :--- | :--- | :--- |
| Horizontal 3 instance | 0,94 – 1,12 detik | 300 / 300 | 268 – 319 |
| Horizontal 4 instance | 0,95 – 1,04 detik | 300 / 300 | 289 – 316 |
| Vertical (1 instance, 2 CPU, 1 GB) | 1,93 detik | 300 / 300 | ≈ 155 |

![Load test vertical scaling](bukti/bukti-vertical-besar.png)


**Temuan dari eksperimen:**

- **Horizontal sekitar 2 kali lebih cepat** daripada satu instance besar (sekitar 1 detik vs 1,93 detik) pada beban yang sama. Kedua skenario menyelesaikan 300 dari 300 request tanpa kegagalan, sehingga perbedaannya ada pada kecepatan, bukan keberhasilan.
- **Satu instance 2 CPU, 1 GB tetap lebih lambat daripada 3 instance biasa**, meskipun resource-nya lebih besar. Dugaan (belum diuji): satu proses Python membatasi dirinya sendiri karena seluruh thread berjalan dalam satu interpreter, sedangkan beberapa instance berarti beberapa proses terpisah yang bekerja paralel.
- Pengujian vertical hanya dilakukan pada satu konfigurasi (2 CPU, 1 GB), sehingga pengaruh besar kecilnya resource terhadap hasil tidak diukur.

**Kesimpulan untuk TicketGo:** *Horizontal Scaling lebih tangguh* karena:

- Kapasitas dibagi, sehingga tidak ada satu proses yang menanggung seluruh koneksi saat lonjakan.
- Tidak ada titik gagal tunggal: pada vertical, semua request bergantung pada satu instance. Jika instance itu jenuh atau mati, seluruh layanan terdampak. Pada horizontal, satu instance yang gagal hanya mengurangi kapasitas.
- Vertical Scaling punya batas atas (satu mesin hanya bisa diperbesar sampai batas perangkat keras), sedangkan horizontal dapat terus ditambah selama Load Balancer dan jaringan sanggup.

Vertical Scaling tetap relevan untuk komponen yang sulit dipecah (misalnya basis data utama), tetapi untuk lapisan aplikasi *stateless* seperti pada simulasi ini, pendekatan horizontal lebih cocok.

> **Catatan data pembanding:** anggota kelompok lain sebelumnya menjalankan pengujian di mesin berbeda (MacBook) dengan hasil 4 instance ≈ 0,76 – 0,78 detik dan vertical ≈ 19,57 detik. Konfigurasi resource pada pengujian vertical tersebut tidak terdokumentasi dan angkanya tidak dapat direproduksi di mesin yang dipakai untuk laporan ini, sehingga tidak dijadikan dasar perbandingan.

### Analisis No. 3 — Keterbatasan Simulasi vs Auto-Scaling Cloud Sungguhan

Di simulasi ini, penambahan `app4` dilakukan **manual**: manusia mengedit `docker-compose.yml` dan `nginx.conf`, lalu me-restart stack. Pada cloud sungguhan (misalnya AWS Auto Scaling Group), proses itu berjalan **otomatis berdasarkan metrik**, tanpa campur tangan manusia.

| Keterbatasan Simulasi Ini | Kondisi di Cloud Sungguhan |
| :--- | :--- |
| Jumlah instance ditentukan manual dan tetap setelah dijalankan | Jumlah instance naik/turun otomatis sesuai beban (scale-out dan scale-in) |
| Daftar backend ditulis statis di `nginx.conf` | Instance baru otomatis didaftarkan ke Load Balancer (service discovery / target group) |
| Tidak ada pemantauan CPU atau jumlah request | Metrik dikumpulkan terus-menerus (CPU, request count, latensi) |
| Instance yang mati tidak terdeteksi atau diganti | Instance yang gagal terdeteksi lewat *health check* dan diganti otomatis |
| Semua berjalan di satu laptop (sumber daya fisik tetap) | Sumber daya berasal dari *pool* besar (*resource pooling*) |
| Restart stack menyebabkan jeda layanan | Instance baru ditambahkan tanpa menghentikan layanan yang berjalan |
| Beban ringan (`sleep 0.05`) sehingga 3 dan 4 instance tidak berbeda waktunya | Beban nyata (basis data, komputasi, I/O) membuat tambahan instance berdampak jelas |

**Komponen yang dibutuhkan agar proses manual menjadi otomatis:**

1. **Metric collector**: mengumpulkan metrik (CPU, memori, jumlah request, latensi) dari tiap instance, misalnya Prometheus atau CloudWatch.
2. **Auto-scaler (scaling policy)**: membandingkan metrik dengan ambang batas (misalnya CPU > 70% selama 2 menit → tambah instance) lalu memerintahkan pembuatan atau penghapusan instance.
3. **Health check**: Load Balancer memeriksa kesehatan setiap instance secara berkala dan hanya meneruskan trafik ke instance yang sehat. Instance yang gagal diganti otomatis.
4. **Service discovery / dynamic registration**: instance baru otomatis masuk ke daftar backend Load Balancer, menggantikan penulisan `server appN:8000;` secara manual.
5. **Template instance (image/launch template)**: definisi instance yang seragam (seperti `Dockerfile` di sini) agar instance baru identik dan siap pakai tanpa konfigurasi manual.
6. **Orkestrator**: platform yang menjalankan semua ini bersama, misalnya Kubernetes (Horizontal Pod Autoscaler) atau AWS Auto Scaling Group.

### Kesimpulan

Load Balancer berhasil membagi 300 request secara merata ke 3 instance (100 per instance) dan 4 instance (75 per instance) tanpa request gagal. Pada beban yang sama, 3 atau 4 instance menyelesaikan pekerjaan dalam sekitar 1 detik, sedangkan satu instance besar (2 CPU, 1 GB) membutuhkan 1,93 detik. Untuk lonjakan mendadak seperti TicketGo, Horizontal Scaling di belakang Load Balancer lebih tangguh dan lebih mudah dikembangkan. Keterbatasannya, penambahan instance di simulasi ini masih manual, sehingga kondisi nyata memerlukan *auto-scaling* berbasis metrik dan *health check*.

## Struktur Submission

```
tugas-10-arsitektur-cloud-skalabel/
├── README.md
├── JURNAL.md
├── docker-compose.yml
├── docker-compose-vertical.yml
├── app/
│   └── app.py
├── nginx/
│   └── nginx.conf
│   └── nginx-vertical.conf
├── load_test.py
└── bukti/          # Output load test (horizontal vs vertical), screenshot docker compose ps
```

## Rubrik Penilaian (Tugas 10)

| Komponen | Bobot | Kriteria |
|---|---|---|
| LB & multi-instance berjalan | 30% | Nginx berhasil mendistribusikan request ke ≥3 instance berbeda |
| Load test & bukti distribusi | 25% | Angka konkret request per instance, bukan klaim tanpa data |
| Analisis Horizontal vs Vertical | 25% | Perbandingan berbasis hasil eksperimen sendiri, bukan teori generik |
| Analisis keterbatasan vs auto-scaling nyata | 10% | Paham perbedaan simulasi manual vs mekanisme otomatis di cloud asli |
| Proses & kontribusi kelompok | 10% | `JURNAL.md`, commit history |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya konsep umum load balancing ke AI; **tidak boleh** meminta AI menuliskan isi `# TODO` di `app/app.py`, `nginx/nginx.conf`, atau `load_test.py`. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- `JURNAL.md` wajib mencatat apa yang terjadi jika satu instance `app` dimatikan saat load test berjalan (jalankan skenario ini dan catat hasilnya, jangan cuma diklaim tanpa data).
