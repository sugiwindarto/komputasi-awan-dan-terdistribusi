# Jurnal Proses — Tugas 13

## Proses audit
- Pelanggaran yang ditemukan pertama kali vs yang baru ketemu setelah diskusi ulang: ...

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

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| ... | ... | ... | ... | ... |
