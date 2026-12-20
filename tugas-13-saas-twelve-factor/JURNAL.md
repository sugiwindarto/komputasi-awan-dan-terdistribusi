# Jurnal Proses — Tugas 13

## Proses audit

Audit dilakukan dengan membaca `bad_app.py` baris per baris, lalu memetakan setiap temuan ke Factor I (Codebase), II (Dependencies), atau III (Config).
| No | Temuan | Lokasi | Factor | Tingkat kesulitan menemukan |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `import requests` tidak dideklarasikan di file dependency mana pun | Baris 12 | II | Langsung terlihat |
| 2 | `DATABASE_URL` berisi username dan password | Baris 14 | III | Langsung terlihat |
| 3 | `PAYMENT_API_KEY` (key live) di kode | Baris 15 | III | Langsung terlihat |
| 4 | `LOG_PATH` ke `/Users/developer-a/...` dan pemakaiannya di `catat_log()` | Baris 17, 30–32 | III (dan I: tidak portabel) | Langsung terlihat |
| 5 | URL *payment gateway* di-hardcode di dalam fungsi | Baris 23 | III | Perlu pembacaan lebih teliti (tersembunyi di dalam fungsi) |
| 6 | `print(f"... {DATABASE_URL}")` mencetak password ke log | Baris 36 | III (kebocoran kredensial) | Perlu pembacaan lebih teliti (masalah muncul saat dijalankan, bukan pada deklarasi) |
| 7 | `requests.post()` tanpa `timeout` | Baris 22–26 | Reliabilitas (di luar tiga faktor, tapi terkait konfigurasi) | Perlu pembacaan lebih teliti |
| 8 | Risiko alur kerja kelompok: salinan folder manual atau file lokal/rahasia (`.env`, `.venv/`, `*.log`) ikut ter-commit | Bukan di kode | I | Muncul saat membahas cara kerja kelompok, bukan dari membaca kode |

Temuan 1–4 sesuai dengan tiga kategori petunjuk di soal dan terlihat langsung dari kode. Temuan 5–8 tidak disebut langsung dalam daftar petunjuk soal dan memerlukan pembacaan yang lebih teliti serta pembahasan dampaknya, terutama temuan 6 (kebocoran password lewat log) yang berdampak keamanan paling besar.

* **Pelanggaran yang ditemukan pertama kali vs yang baru ketemu setelah diskusi ulang:**
  * **Ditemukan pertama kali** (terlihat langsung dari kode dan sesuai petunjuk soal): `DATABASE_URL` dan `PAYMENT_API_KEY` yang di-hardcode (baris 14–15), `LOG_PATH` ke `/Users/developer-a/...` (baris 17), dan `import requests` tanpa file dependency (baris 12).
  * **Baru ketemu setelah diskusi ulang:** URL *payment gateway* yang di-hardcode di dalam fungsi (baris 23), `print` yang membocorkan password database ke log (baris 36), `requests.post()` tanpa `timeout` (baris 22–26), dan risiko alur kerja Factor I (salinan folder manual serta file lokal/rahasia yang ikut ter-commit).


## Proses perbaikan
- Kendala saat membuat `fixed_app.py`:
1. **Error `Environment variable wajib 'DATABASE_URL' belum diset atau kosong` saat pengujian di terminal**
   * **Kendala:** Ketika menguji skenario sukses, perintah `DATABASE_URL=...` sempat diletakkan *setelah* `python3 fixed_app.py` serta digabung dua kali dengan path `python app/fixed_app.py` padahal posisi direktori terminal sudah berada di dalam folder `app/`. Akibatnya, shell (zsh) memperlakukan nilai variabel tersebut sebagai argumen baris perintah biasa (`sys.argv`), sehingga `os.getenv("DATABASE_URL")` tetap membaca nilai kosong dan memicu error *fail-fast*.
   * **Solusi:** Memindahkan deklarasi *environment variable* ke **sebelum** perintah `python3 fixed_app.py`, serta menyesuaikan pemanggilan path file dengan direktori kerja aktif di terminal (`python3 fixed_app.py` dari dalam folder `app/`, atau `python app/fixed_app.py` dari folder *root* proyek).

2. **Menentukan lokasi pengujian *environment variable* tanpa *hardcode***
   * **Kendala:** Muncul kebingungan di mana nilai konfigurasi uji coba harus ditaruh agar `fixed_app.py` bisa dijalankan tanpa menulis ulang nilai *dummy* ke dalam kode sumber.
   * **Solusi:** Menggunakan injeksi *environment variable* sementara (*inline*) langsung di terminal sehingga nilai hanya hidup di memori proses saat perintah dijalankan dan tidak tersimpan di kode. Daftar nama variabel didokumentasikan secara aman di `.env.example`, sedangkan file `.env` lokal (jika digunakan) dikecualikan melalui `.gitignore`.

3. **Memastikan kebutuhan lingkungan isolasi (Docker vs *virtual environment*)**
   * **Kendala:** Sempat perlu dipastikan apakah Docker Desktop wajib dinyalakan untuk memvalidasi portabilitas aplikasi seperti di lingkungan produksi Linux.
   * **Solusi:** Karena tugas tidak menyertakan `Dockerfile` maupun layanan database aktif, pengujian cukup dilakukan menggunakan Python *virtual environment* (`.venv`) yang terisolasi untuk membuktikan `requirements.txt` berjalan bersih dan bebas konflik dengan paket global.

4. **Menghindari penambahan dependensi eksternal baru**
   * **Kendala:** Untuk memuat file `.env` otomatis atau menulis log dengan rapi, banyak contoh kode memakai pustaka pihak ketiga tambahan (seperti `python-dotenv`). Namun, menambah paket baru akan memperluas ruang lingkup dependensi yang harus dipelihara dan dikunci.
   * **Solusi:** Memaksimalkan pustaka standar Python (`os`, `sys`, `logging`, dan `urllib.parse`) agar satu-satunya dependensi eksternal di proyek tetap hanya `requests` beserta dependensi turunannya yang dikunci melalui `pip freeze > requirements.txt`. Konsekuensinya, pengguna perlu menyuplai variabel secara eksplisit lewat shell (misalnya *inline* atau `source .env`).

5. **Mencegah kebocoran kredensial pada log koneksi database**
   * **Kendala:** Di `bad_app.py`, perintah `print(f"Menghubungkan ke database: {DATABASE_URL}")` langsung mencetak *username* dan *password* dalam bentuk *plaintext*.
   * **Solusi:** Menambahkan fungsi `safe_db_target()` menggunakan `urllib.parse.urlparse()` untuk mengekstrak dan menampilkan `host:port/nama_db` saja, sekaligus mengalihkan pencatatan log ke `stdout` melalui `logging.StreamHandler(sys.stdout)`.

6. **Keterbatasan pengujian fungsional *end-to-end***
   * **Kendala:** Sesuai cakupan studi kasus, URL *payment gateway* (`example.com`) dan database PostgreSQL tidak benar-benar aktif sehingga fungsi `kirim_notifikasi_pembayaran()` dan koneksi database asli tidak dapat diuji langsung.
   * **Solusi:** Pengujian difokuskan pada dua skenario utama, yaitu validasi *fail-fast* saat konfigurasi kosong (keluar dengan kode `1`) serta keberhasilan *startup* saat seluruh *environment variable* disuplai nilai *dummy* (keluar dengan kode `0` tanpa menampilkan *password* di log).

## Kendala pengujian di WSL Ubuntu

Pada 20 Desember 2026, kami mengulang pengujian di WSL 2 dengan Ubuntu 24.04.4 LTS. Dua kendala pertama muncul sebelum aplikasi sempat dijalankan.

1. **Gagal mengunduh repositori**
   * **Kendala:** Saat menjalankan `sudo apt update`, muncul pesan `Temporary failure resolving 'security.ubuntu.com'`. Percobaan pertama `git clone` juga terhenti dengan pesan `Could not resolve host: github.com`.
   * **Tindak lanjut:** Kami mencoba kembali melalui skrip pengujian. Kali ini Git berhasil mengunduh seluruh 125 objek. Kami melanjutkan penyiapan lingkungan Python tanpa mengubah kode aplikasi.

2. **Pembuatan *virtual environment* terhenti**
   * **Kendala:** Repositori sudah berhasil diunduh, tetapi Python menampilkan pesan `ensurepip is not available` saat membuat `.venv`.
   * **Solusi:** Kami memasang paket `python3.12-venv` dan menjalankan ulang skrip. [TC-01](bukti/01-WSL-Environment.png) menunjukkan bahwa Python berjalan dari `.venv/bin/python`. Setelah dependensi dipasang, [TC-02](bukti/02-WSL-Dependencies.png) menunjukkan hasil `No broken requirements found.`

3. **Peringatan saat menyalin konfigurasi**
   * **Kendala:** Saat menyalin `.env.example` ke `.env`, perintah `cp -n` menampilkan peringatan bahwa perilaku opsi `-n` dapat berbeda antarversi.
   * **Hasil pemeriksaan:** Salinan berhasil dibuat. Pada [TC-03](bukti/03-WSL-Configuration.png), kami memeriksa aturan Git dengan `git check-ignore -v`. File `.env` diabaikan dan `.env.example` tetap terlacak. Pengujian dilanjutkan dengan nilai *dummy* dari templat.

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 20 Desember 2026 | ChatGPT | Meminta penjelasan konsep umum Twelve-Factor App, khususnya Factor I (Codebase), Factor II (Dependencies), dan Factor III (Config), serta penerapannya dalam pengembangan aplikasi SaaS. | Menjelaskan prinsip satu codebase untuk berbagai lingkungan, deklarasi dependency secara eksplisit, dan pemisahan konfigurasi dari kode sumber menggunakan environment variable. | Menggunakan penjelasan sebagai referensi awal untuk memahami ketiga faktor. Selanjutnya melakukan pemeriksaan dan pencatatan temuan berdasarkan kode sumber secara mandiri. |
| 20 Desember 2026 | ChatGPT | Meminta brainstorming mengenai praktik pengelolaan konfigurasi aplikasi yang aman dan portabel, termasuk penggunaan environment variable, pengelolaan kredensial, serta pencatatan log aplikasi. | Memberikan gambaran manfaat pemisahan konfigurasi dari kode, penggunaan konfigurasi berbeda untuk setiap lingkungan, dan pentingnya menghindari pencatatan informasi sensitif dalam log. | Menggunakan konsep tersebut sebagai bahan pertimbangan dalam memahami tujuan perbaikan aplikasi. Pemilihan pendekatan, penyesuaian konfigurasi, dan implementasi perbaikan dilakukan berdasarkan kebutuhan proyek. |
| 20 Desember 2026 | ChatGPT | Meminta ide skenario pengujian aplikasi setelah perbaikan konfigurasi, khususnya untuk memeriksa kondisi environment variable kosong dan kondisi seluruh konfigurasi telah tersedia. | Menyarankan dua skenario pengujian, yaitu pengujian kegagalan saat konfigurasi wajib tidak tersedia dan pengujian startup ketika konfigurasi telah diberikan, serta pemeriksaan hasil keluaran aplikasi. | Menggunakan ide tersebut sebagai acuan pengujian mandiri melalui terminal menggunakan virtual environment dan environment variable sementara. Hasil pengujian diverifikasi melalui kode keluar proses dan output log aplikasi. |
| 20 Desember 2026 | ChatGPT | Meminta bantuan menyiapkan konfigurasi, memandu pengujian WSL, dan mendokumentasikan hasilnya. | ChatGPT membuat `.env.example`, `.gitignore`, dan skrip lokal `uji13.sh`, lalu membantu menelusuri kendala saat pengujian. | Salman menjalankan pengujian di WSL dan mengunggah enam tangkapan layar. Berdasarkan bukti tersebut, ChatGPT menyusun dan mengunggah analisis di `README.md` serta catatan kendala di `JURNAL.md`. |
