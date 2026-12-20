# Laporan Audit Twelve-Factor App — `bad_app.py`

**Kelompok:**
| Nama | NIM |
| :--- | :--- |
| 103072400047	| SALMAN ALFARIZI |
| 103072400107 | SUGIWINDARTO |
| 103072400121 | JINGGA JIL CARISSA |

## Factor I — Codebase

**Temuan:**

### Kode `app/bad_app.py`
1. Tidak terdapat duplikasi *codebase* terpisah untuk lingkungan *dev*/*staging*/*production*. Namun, penggunaan path absolut lokal `/Users/developer-a/foodgo/logs/app.log` membuat satu *codebase* yang sama tidak portabel saat dijalankan di mesin atau server lain karena path tersebut hanya ada pada perangkat milik satu developer.

### Alur Kerja Kelompok
1. Risiko pelanggaran Factor I dapat terjadi apabila anggota kelompok menyalin folder proyek secara manual (tidak menggunakan satu repositori Git), menyimpan kode per lingkungan secara permanen di *branch*/folder berbeda, atau tidak sengaja meng-*commit* file lokal/rahasia seperti `.env`, `.venv/`, `__pycache__/`, dan `*.log`. Hal ini dapat menyebabkan ketidakcocokan kode antar-lingkungan serta kebocoran kredensial ke riwayat Git.

**Perbaikan:**
* Menggunakan **satu repositori Git tunggal** yang melacak kode sumber aplikasi untuk semua lingkungan (*local*, *staging*, dan *production*); perbedaan antar-lingkungan diatur melalui konfigurasi (*environment variable*), bukan lewat salinan kode berbeda.
* Menambahkan file **`.gitignore`** agar file lokal dan rahasia (`.env`, `.venv/`, `venv/`, `__pycache__/`, `*.pyc`, `*.log`) tidak ikut masuk ke *version control*.
* Menghapus asumsi path lokal developer di dalam kode sehingga satu *codebase* dapat langsung di-*deploy* ke sistem operasi atau server mana pun.

## Factor II — Dependencies

**Temuan:**
(`import requests`):** Aplikasi mengimpor pustaka pihak ketiga `requests`, tetapi tidak ada file deklarasi dependency (`requirements.txt`, `pyproject.toml`, atau `Pipfile`) yang mencantumkan pustaka tersebut beserta versinya. Akibatnya, saat dijalankan di server, kontainer, atau laptop anggota kelompok lain yang bersih, aplikasi akan langsung gagal dengan `ModuleNotFoundError: No module named 'requests'`. Kalaupun `requests` sudah terpasang secara global di sistem, perbedaan versi antar-lingkungan berisiko memicu bug atau ketidakkonsistenan perilaku.

**Perbaikan:**
* Mengisolasi pustaka menggunakan *virtual environment* (`python3 -m venv .venv`).
* Mendeklarasikan `requests` secara eksplisit beserta versi terkunci (`==`) dan dependensi turunannya (`certifi`, `charset-normalizer`, `idna`, `urllib3`) di dalam file **`requirements.txt`** menggunakan perintah `pip freeze > requirements.txt`.

Isi file `requirements.txt`:

```text
certifi==2026.11.20
charset-normalizer==3.5.3
idna==3.22
requests==2.34.2
urllib3==2.8.1
```

## Factor III — Config

**Temuan 1:**
Kredensial sensitif dan endpoint layanan eksternal ditulis langsung (*hardcoded*) di dalam kode sumber:
* **Baris 14:** `DATABASE_URL = "postgresql://admin:SuperSecret123@db.internal.foodgo.com:5432/orders"` — menyimpan kredensial (*username* dan *password* *plaintext*), alamat host, port, dan nama database internal di kode.
* **Baris 15:** `PAYMENT_API_KEY = "sk_live_4f9a8b2c1d3e4f5a6b7c8d9e0f1a2b3c"` — menyimpan API *key* produksi (*live*) langsung di kode sumber.
* **Baris 23:** `"[https://api.paymentgateway.example.com/v1/notify](https://api.paymentgateway.example.com/v1/notify)"` — menyimpan URL endpoint *payment gateway* secara *hardcoded* di dalam fungsi `kirim_notifikasi_pembayaran()`.
* **Temuan keamanan terkait (baris 36):** `print(f"Menghubungkan ke database: {DATABASE_URL}")` mencetak seluruh string `DATABASE_URL` termasuk *password* ke output log secara *plaintext*.
* **Dampak:** Kredensial terekspos di riwayat Git (berisiko kebocoran dan penyalahgunaan), sulit melakukan rotasi *key*, serta lingkungan *development*/*staging* tidak bisa diarahkan ke database atau *sandbox gateway* berbeda tanpa mengubah kode sumber (berisiko menembak server produksi).

**Perbaikan 1:**
* Memindahkan `DATABASE_URL`, `PAYMENT_API_KEY`, dan `PAYMENT_GATEWAY_URL` ke *environment variable* yang dibaca melalui helper `get_required_env()` berbasis `os.getenv()`. Jika salah satu variabel wajib belum diset atau kosong, aplikasi menerapkan *fail-fast* dengan menampilkan pesan error jelas lalu berhenti (`sys.exit(1)`).
* Menambahkan opsi konfigurasi `PAYMENT_TIMEOUT_SECONDS` (default `"10"`) lewat *environment variable* dan meneruskannya ke parameter `timeout` pada `requests.post()` agar request tidak menggantung tanpa batas.
* Menyediakan file **`.env.example`** (tanpa nilai rahasia asli) sebagai dokumentasi daftar variabel yang wajib diisi saat *deployment*, sementara file `.env` asli dikecualikan melalui `.gitignore`.
* Menambahkan helper `safe_db_target()` menggunakan `urllib.parse.urlparse()` agar log hanya menampilkan `host:port/nama_db` tanpa *username* dan *password*.
* *(Tindak lanjut keamanan)*: Jika kredensial asli seperti API *key* atau *password* database sempat ter-*commit* ke Git, segera lakukan rotasi/pencabutan kunci pada penyedia layanan.

**Temuan 2:**
Path file lokal milik satu komputer developer di-*hardcode* di dalam kode:
* **Baris 17:** `LOG_PATH = "/Users/developer-a/foodgo/logs/app.log"`
* **Baris 30–32:** Fungsi `catat_log(pesan)` langsung membuka path tersebut dengan `open(LOG_PATH, "a")`.
* **Dampak:** Struktur direktori `/Users/developer-a/...` bersifat spesifik untuk macOS milik satu orang sehingga akan menyebabkan `FileNotFoundError` saat dijalankan di server Linux, Docker, atau laptop anggota kelompok lain.

**Perbaikan 2:**
* Menghapus konstanta `LOG_PATH` lokal yang *hardcoded* dan mengalihkan pencatatan log ke **`stdout`** menggunakan modul standar Python `logging.StreamHandler(sys.stdout)` (sekaligus selaras dengan **Factor XI — Logs**, memperlakukan log sebagai *event stream* yang dikelola platform/server).
* Menjadikan tingkat verbositas log dapat dikonfigurasi melalui *environment variable* `LOG_LEVEL` (default `"INFO"`).
* *(Catatan alternatif)*: Jika pencatatan ke file lokal tetap dibutuhkan pada lingkungan tertentu, lokasi path file harus dibaca dari *environment variable* `LOG_PATH` (tanpa default ke folder `/Users/...`) dan membuat direktori induknya secara dinamis dengan `pathlib.Path(log_path).parent.mkdir(parents=True, exist_ok=True)`.

## Ringkasan Perubahan di `fixed_app.py`

* **Factor I (Codebase & Portabilitas):** Menghapus ketergantungan path absolut `/Users/developer-a/foodgo/logs/app.log` sehingga aplikasi portabel di berbagai sistem operasi dan server; melengkapi proyek dengan `.gitignore` agar `.env`, `.venv/`, dan file log tidak masuk Git.
* **Factor II (Dependencies):** Menambahkan file `requirements.txt` dengan versi `requests` (dan dependensi turunannya) yang terkunci (`==`); seluruh modul tambahan yang dipakai di `fixed_app.py` (`logging`, `os`, `sys`, `urllib.parse`) merupakan pustaka standar Python sehingga tidak menambah dependensi eksternal baru.
* **Factor III (Config):**
  * Memindahkan `DATABASE_URL`, `PAYMENT_API_KEY`, dan endpoint `PAYMENT_GATEWAY_URL` ke *environment variable* melalui `get_required_env()` dengan validasi *fail-fast* pada blok `if __name__ == "__main__":`.
  * Menyertakan template `.env.example` yang hanya berisi *placeholder* aman tanpa kredensial asli.
  * Menambahkan `PAYMENT_TIMEOUT_SECONDS` (env var opsional, default `10`) pada panggilan `requests.post()`.
  * Menambahkan `LOG_LEVEL` (env var opsional, default `INFO`) untuk mengatur level logging.
* **Perbaikan Keamanan & Reliabilitas Tambahan:**
  * Mengubah `catat_log()` agar menulis ke `stdout` melalui `logging.StreamHandler(sys.stdout)` (selaras dengan Factor XI — Logs).
  * Menambahkan `safe_db_target()` untuk menyamarkan *username* dan *password* pada output log koneksi database.
  * Menambahkan parameter `timeout` pada `requests.post()` agar aplikasi tidak menggantung jika *payment gateway* lambat merespons.
