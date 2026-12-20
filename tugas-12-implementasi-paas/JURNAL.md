# Jurnal Proses — Tugas 12

## Platform PaaS dipilih
Selain faktor biaya (tier gratis *Beginner* tanpa kartu kredit), terdapat beberapa alasan teknis dan praktis yang mendasari pemilihan **PythonAnywhere** untuk *deployment* aplikasi Flask pada Tugas 12

* **Dirancang khusus untuk ekosistem Python:** PythonAnywhere dibangun untuk menjalankan aplikasi Python (seperti Flask dan Django) melalui mekanisme WSGI bawaan. Untuk aplikasi sederhana dengan endpoint `/` dan `/health`, tim tidak perlu menyiapkan `Dockerfile`, mengatur *reverse proxy*, maupun menjalankan server produksi terpisah seperti `gunicorn`.
* **Lebih siaga tanpa *spin-down* singkat:** Berbeda dari layanan *free tier* berbasis kontainer yang menonaktifkan *instance* setelah periode tanpa trafik dan memicu jeda *cold start*, web app di PythonAnywhere tidak ditidurkan setiap beberapa menit tidak aktif. Hal ini membantu tautan publik tetap cepat merespons saat dosen atau asisten melakukan pengecekan (dengan tetap memperhatikan batas masa aktif/perpanjangan di dashboard).
* **Lingkungan *debugging* lengkap langsung di browser:** Konsol Bash, editor file, dan **Error log** tersedia dalam satu dashboard. Ketika terjadi kendala (seperti `ModuleNotFoundError` pada konfigurasi WSGI), tim dapat langsung menelusuri *stack trace* dan struktur direktori tanpa memasang SSH *client* atau mengatur kunci SSH di laptop.
* **Proses pembaruan ringan (*reload* cepat):** Perubahan kecil pada kode atau file WSGI cukup disimpan lalu diterapkan dengan tombol **Reload**, tanpa harus menunggu proses *build* ulang *image* kontainer dari awal.
* **Transparansi konsep server Python:** Sistem operasi, *patching* keamanan, domain `.pythonanywhere.com`, dan HTTPS/TLS sudah dikelola penuh oleh platform, tetapi tim tetap berinteraksi langsung dengan *virtual environment*, `sys.path`, dan file WSGI. Hal ini memberi gambaran nyata mengenai cara kerja koneksi aplikasi Flask ke server web.
* **Minim hambatan verifikasi & risiko tagihan:** Karena tidak mensyaratkan verifikasi kartu pembayaran (yang sebelumnya memicu *card declined* saat mencoba Render), proses penyiapan lebih lancar sekaligus menghindari risiko tagihan tidak sengaja.

### Catatan *Trade-off*

Pemilihan PythonAnywhere paling sesuai untuk aplikasi Python murni berskala kecil atau proyek akademik. Untuk layanan produksi berskala besar, aplikasi multi-bahasa, atau alur kerja yang mengandalkan *auto-deploy* ketat dari Git tanpa menyentuh konfigurasi server secara manual, platform berbasis Git/kontainer seperti Render umumnya lebih rapi untuk dikelola dalam jangka panjang.

## Kendala saat deploy
1. **Port 5000 sudah digunakan saat uji lokal di macOS**
   * **Gejala / pesan log:**
     ```text
     Address already in use
     Port 5000 is in use by another program. Either identify and stop that program, or start the server with a different port.
     On macOS, try searching for and disabling 'AirPlay Receiver' in System Settings.
     ```
   * **Penyebab:** Pada macOS, port `5000` secara default dipakai oleh layanan sistem AirPlay Receiver (*Control Center*).
   * **Solusi:** Menjalankan aplikasi pada port alternatif menggunakan *environment variable* (`PORT=5001 python3 app.py`) tanpa mengubah kode sumber maupun pengaturan sistem. Cara ini sekaligus memvalidasi bahwa `app.py` sudah membaca variabel `PORT` dari lingkungan.

3. **Penyesuaian konfigurasi `Root Directory` dan `Start Command` di Render**
   * **Gejala:** Sebelum *deploy*, kolom `Root Directory` terisi dengan garis miring di akhir (`tugas-12-implementasi-paas/app/`) dan `Start Command` hanya berisi `gunicorn app:app`.
   * **Penyebab:** Perintah `gunicorn` secara default tidak mengikat ke `0.0.0.0:$PORT` yang disediakan platform PaaS.
   * **Solusi:** Menghapus garis miring di akhir menjadi `tugas-12-implementasi-paas/app` serta melengkapi `Start Command` menjadi `gunicorn app:app --bind 0.0.0.0:$PORT` agar layanan mendengarkan jaringan internal dan *port* dinamis dari platform.

4. **Kartu pembayaran ditolak (*card declined*) saat mengakses Render**
   * **Gejala:** Meskipun paket yang dipilih sudah berada di tier gratis (`$0/month`, `0.1 CPU`, `512 MB RAM`, `Free`), akses untuk melanjutkan *deploy* di Render gagal karena kartu ditolak (*declined*).
   * **Penyebab:** Sistem verifikasi kartu platform menolak kartu pembayaran (umum terjadi pada kartu lokal/virtual saat otorisasi transaksi internasional). Sesuai aturan tugas, tim tidak diwajibkan menggunakan platform yang memerlukan kartu kredit.
   * **Solusi:** Memigrasikan *deployment* ke **PythonAnywhere** (paket gratis *Beginner*, tanpa kartu kredit) yang juga direkomendasikan dalam panduan tugas. Proses dilanjutkan dengan melakukan *clone* repositori lewat konsol Bash, membuat `venv`, memasang `requirements.txt`, dan menyiapkan Web App secara manual.

5. **`ModuleNotFoundError: No module named 'app'` pada WSGI PythonAnywhere**
   * **Gejala / pesan log:** Muncul di *Error log* saat mengakses aplikasi setelah *reload* (`2026-12-20 09:19:42`–`09:20:37`):
     ```
     Error running WSGI application
     ModuleNotFoundError: No module named 'app'
       File "/var/www/jinggajilcarissa_pythonanywhere_com_wsgi.py", line 24, in <module>
         from app import app as application
     ```
   * **Penyebab:** Path folder yang dimasukkan ke `sys.path` (`/home/jinggajilcarissa/komputasi-awan-dan-terdistribusi/tugas-12-implementasi-paas/app`) tidak sesuai dengan lokasi aktual file `app.py` di direktori akun PythonAnywhere (atau `app.py` tidak berada di subfolder tersebut).
   * **Solusi:** Memverifikasi lokasi sebenarnya menggunakan perintah `ls -la` atau `find /home/jinggajilcarissa -name "app.py"` di konsol Bash, lalu menyamakan nilai variabel `path` di `/var/www/jinggajilcarissa_pythonanywhere_com_wsgi.py` (tanpa `/app.py` di akhir) beserta kolom **Source code** dan **Virtualenv** di tab **Web**, kemudian menekan **Save** dan **Reload**. *(Catatan: perbarui baris ini dengan path absolut final yang terbukti berhasil setelah reload.)*

6. **Blok `def application(...)` bawaan template WSGI tertinggal aktif**
   * **Gejala:** Pada file `/var/www/jinggajilcarissa_pythonanywhere_com_wsgi.py`, meskipun variabel `HELLO_WORLD` sudah diberi komentar dan baris `from app import app as application` sudah ditambahkan, fungsi bawaan `def application(environ, start_response):` masih aktif di baris bawahnya.
   * **Penyebab:** Template default *Hello World* PythonAnywhere belum dihapus sepenuhnya saat mengedit file WSGI. Hal ini berisiko menimpa objek `application` milik Flask sehingga `/` akan memicu `NameError: name 'HELLO_WORLD' is not defined` dan `/health` mengembalikan `404 Not Found`.
   * **Solusi:** Menghapus seluruh kode boilerplate bawaan di file WSGI dan hanya menyisakan konfigurasi bersih berisi `sys.path.insert(0, path)` diikuti `from app import app as application`.


## Link aplikasi aktif
- https://jinggajilcarissa.pythonanywhere.com/
- https://jinggajilcarissa.pythonanywhere.com/health

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 2026-12-20 | Gemini | Menempelkan instruksi Tugas 12 serta menanyakan alur pengerjaan, rekomendasi platform PaaS gratis, dan kebutuhan isi folder `bukti/`. | Rekomendasi perbandingan umum Render vs. PythonAnywhere (*free tier* tanpa kartu), alur umum *deploy* (uji lokal → siapkan server → unggah ke GitHub → *deploy*), daftar tangkapan layar `bukti/`, serta kerangka `README.md` dan `JURNAL.md`. | Tim memilih alur pengerjaan sesuai kebutuhan repo, melengkapi sendiri `# TODO` pada `app/app.py`, mengambil tangkapan layar asli di folder `bukti/`, serta menulis sendiri analisis PaaS vs. IaaS berdasarkan pengalaman Tugas 11. |
| 2026-12-20 | Gemini | Meminta peninjauan draft `app/app.py` dan menanyakan penyebab error `Address already in use` pada port `5000` di macOS. | Masukan pengecekan minor (tanda kutip *docstring*, sisa teks `TODO:`, dan konversi objek `datetime` ke string pada `/health`), serta info bahwa port `5000` terpakai oleh AirPlay Receiver macOS dengan opsi memakai variabel `PORT=5001`. | Memperbaiki sendiri kode *docstring*, respons teks pada route `/`, dan serialisasi waktu pada `/health`, lalu menjalankan uji lokal di `http://localhost:5001` hingga halaman utama dan `/health` valid. |
| 2026-12-20 | Gemini | Mengirimkan tangkapan layar konfigurasi awal Render untuk dicek dan melaporkan kendala kartu ditolak (*card declined*). | Saran merapikan garis miring di akhir `Root Directory`, menambahkan `--bind 0.0.0.0:$PORT` pada `Start Command`, serta beralih ke PythonAnywhere (*Beginner* tanpa kartu kredit) sesuai opsi rekomendasi dosen. | Memutuskan migrasi ke PythonAnywhere agar tidak menggunakan kartu pembayaran, lalu melakukan `git clone`, pembuatan `venv`, dan instalasi `requirements.txt` secara mandiri melalui konsol Bash. |
| 2026-12-20 | Gemini | Melaporkan *error log* `ModuleNotFoundError: No module named 'app'` serta menempelkan isi file konfigurasi WSGI PythonAnywhere untuk mencari akar masalahnya. | Penjelasan kemungkinan ketidakcocokan `path` pada `sys.path`, identifikasi blok `def application(...)` bawaan *Hello World* yang menimpa objek Flask, dan contoh struktur bersih konfigurasi WSGI beserta perintah pengecekan lokasi `app.py`. | Mengecek lokasi absolut `app.py` di konsol Bash, membersihkan file `/var/www/jinggajilcarissa_pythonanywhere_com_wsgi.py`, menyamakan kolom *Source code* & *Virtualenv* di tab **Web**, lalu melakukan *Reload* dan verifikasi URL publik. |
| 2026-12-20 | Gemini | Meminta bantuan menyusun kerangka poin kendala saat *deploy* untuk `JURNAL.md` serta merangkum alasan logis memilih PythonAnywhere (selain faktor gratis). | Daftar terstruktur kendala teknis yang ditemui beserta poin pertimbangan teknis PythonAnywhere (fokus ekosistem Python/WSGI, tanpa *spin-down* singkat, *debugging* di browser, *reload* cepat, dan *trade-off*). | Menyunting ulang narasi dengan bahasa tim sendiri sesuai hasil verifikasi akhir (path aktual, status aplikasi *live*, dan bukti tangkapan layar), tidak disalin mentah. |
| 2026-12-20 | ChatGPT | Meminta bantuan menyusun pembahasan Soal 3 dengan mengaitkan penggunaan Docker pada Tugas 11 dan PythonAnywhere pada Tugas 12. | Contoh kebutuhan pustaka Pango untuk membuat struk PDF serta pertimbangan memilih *custom container* atau VM jika platform PaaS tidak mendukung pustaka atau driver yang diperlukan. | Salman memilih Soal 3 dan menentukan acuan pembahasan. ChatGPT menyusun teks analisis dan tabel perbandingan, lalu mengunggahnya langsung ke `README.md` beserta catatan penggunaan AI di `JURNAL.md`. |
| 2026-12-20 | ChatGPT | Meminta ide struktur analisis Soal 2 tentang pembagian tanggung jawab kelompok dan platform PaaS serta konsep *Shared Responsibility*, sekaligus bantuan merapikan struktur README. | Menjelaskan pembagian tanggung jawab pada infrastruktur, sistem operasi, runtime, aplikasi, dan keamanan serta memberikan kerangka tabel analisis. | Menyusun sendiri tabel perbandingan dan penjelasan berdasarkan pengalaman deployment PythonAnywhere, lalu merapikan README dan menyesuaikannya dengan bukti pengujian. |