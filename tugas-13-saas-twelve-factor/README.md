# Tugas 13 (Pekan 13) — SaaS & Twelve-Factor App

**Materi terkait:** Software as a Service (SaaS), Twelve-Factor App Methodology.

## Kontribusi anggota

| Nama | NIM | Kontribusi | Riwayat commit |
| --- | --- | --- | --- |
| Jingga Jil Carissa | 103072400121 | Mengaudit `bad_app.py`, menerapkan perbaikan pada `fixed_app.py`, dan mencatat dependensi di `requirements.txt`. Mendokumentasikan proses perbaikan dan hasil uji di macOS. | [JinggaJilca](https://github.com/sugiwindarto/komputasi-awan-dan-terdistribusi/commits/main/tugas-13-saas-twelve-factor?author=JinggaJilca) |
| Salman Alfarizi | 103072400047 | Menjalankan enam skenario pengujian di WSL Ubuntu dan mengunggah bukti TC-01 hingga TC-06. Menambahkan `.env.example`, `.gitignore`, analisis hasil uji, dan catatan kendala dengan bantuan ChatGPT. | [Caverna-Nexus](https://github.com/sugiwindarto/komputasi-awan-dan-terdistribusi/commits/main/tugas-13-saas-twelve-factor?author=Caverna-Nexus), [salmanalfarisi575](https://github.com/sugiwindarto/komputasi-awan-dan-terdistribusi/commits/main/tugas-13-saas-twelve-factor?author=salmanalfarisi575) |
| Sugiwindarto | 103072400107 | Merangkum hasil audit Faktor I–III, menjelaskan variabel konfigurasi, dan menulis kesimpulan di `README.md`. Mencatat proses audit di `JURNAL.md`. | [sugiwindarto](https://github.com/sugiwindarto/komputasi-awan-dan-terdistribusi/commits/main/tugas-13-saas-twelve-factor?author=sugiwindarto) |

## Studi Kasus

Aplikasi SaaS sering **rusak saat dipindahkan** dari laptop developer ke lingkungan produksi ("kerja di laptop saya, kok di server error?"). Penyebab paling umum: konfigurasi hardcoded, dependency tidak terkunci versinya, dan asumsi lingkungan lokal yang tidak berlaku di server.

## Tugas Kelompok

Di folder `app/` disediakan **aplikasi contoh yang sengaja melanggar beberapa prinsip Twelve-Factor App** (`bad_app.py`). Tugas kalian:

1. **Audit** — temukan dan catat pelanggaran terhadap 3 faktor berikut (fokus tugas ini, sesuai arahan materi):
   - **Factor I — Codebase**: satu codebase yang dilacak di version control, banyak deploy.
   - **Factor II — Dependencies**: deklarasikan & isolasi dependency secara eksplisit, jangan asumsikan package "sudah pasti ada" di sistem.
   - **Factor III — Config**: simpan konfigurasi (kredensial, endpoint, feature flag) di **environment variable**, bukan hardcoded di kode.
2. **Perbaiki** `bad_app.py` menjadi versi yang sesuai Twelve-Factor App — simpan versi perbaikan sebagai `app/fixed_app.py` (biarkan `bad_app.py` apa adanya sebagai bukti "before").
3. Tulis **laporan audit** (gunakan [`AUDIT-TEMPLATE.md`](AUDIT-TEMPLATE.md)) yang memetakan tiap pelanggaran ke perbaikannya.

## Petunjuk yang Harus Dicari di `bad_app.py`

Tanpa memberi tahu semua jawabannya (kalian yang harus menemukan), berikut kategori masalah yang perlu diwaspadai:
- Kredensial atau URL database yang ditulis langsung di kode.
- Dependency yang diimpor tapi tidak dicantumkan versinya di manapun (atau tidak ada `requirements.txt` sama sekali).
- Asumsi path file lokal (mis. `/Users/nama-developer/...`) yang tidak akan ada di server lain.

## Jawaban

Laporan audit lengkap ada di [`AUDIT-TEMPLATE.md`](AUDIT-TEMPLATE.md). Bagian ini meringkas hasilnya.

### Ringkasan Hasil Audit

| Factor | Pelanggaran di `bad_app.py` | Perbaikan di `fixed_app.py` |
| :--- | :--- | :--- |
| **I — Codebase** | Path absolut milik satu developer (`/Users/developer-a/...`, baris 17 dan 30–32) membuat satu codebase tidak portabel ke server atau laptop lain. Dari sisi alur kerja kelompok, ada risiko salinan folder manual atau file lokal/rahasia (`.env`, `.venv/`, `*.log`) ikut ter-commit. | Path lokal dihapus. Satu repositori Git untuk semua lingkungan, dan `.gitignore` mengecualikan `.env`, `.venv/`, `__pycache__/`, dan `*.log`. |
| **II — Dependencies** | `import requests` (baris 12) tidak dideklarasikan di file dependency mana pun. Di mesin bersih, aplikasi gagal dengan `ModuleNotFoundError`, dan versi antar-mesin bisa berbeda. | `requirements.txt` dengan versi terkunci (`==`) termasuk dependensi turunan, dipasang di *virtual environment* (`.venv`). |
| **III — Config** | Kredensial dan endpoint ditulis di kode: `DATABASE_URL` berisi username dan password (baris 14), `PAYMENT_API_KEY` live (baris 15), URL *payment gateway* (baris 23). Baris 36 mencetak `DATABASE_URL` lengkap dengan password ke output (stdout/log). Path log lokal juga di-hardcode (baris 17). | Nilai dibaca dari *environment variable* lewat `get_required_env()` dengan validasi *fail-fast* (`sys.exit(1)` bila kosong). `.env.example` mendokumentasikan nama variabel tanpa nilai asli. `safe_db_target()` hanya menampilkan `host:port/nama_db`. Log dialihkan ke `stdout`. |

Perbaikan tambahan di `fixed_app.py` (keamanan dan reliabilitas):

| Perbaikan | Alasan |
| :--- | :--- |
| `PAYMENT_TIMEOUT_SECONDS` (default `10`) diteruskan ke `timeout` pada `requests.post()` | Request tidak menggantung bila *payment gateway* lambat |
| `LOG_LEVEL` (default `INFO`) | Verbositas log bisa diatur per lingkungan |

> **Tindak lanjut keamanan:** nilai `SuperSecret123` dan `sk_live_...` di `bad_app.py` adalah contoh kasus. Pada kasus nyata, kredensial yang pernah ter-commit harus segera dirotasi atau dicabut di penyedia layanan, karena tetap tersimpan di riwayat Git.

### Variabel Konfigurasi

| Variabel | Wajib | Default | Fungsi |
| :--- | :--- | :--- | :--- |
| `DATABASE_URL` | Ya | — | URL koneksi database |
| `PAYMENT_API_KEY` | Ya | — | API key *payment gateway* |
| `PAYMENT_GATEWAY_URL` | Ya | — | Endpoint notifikasi pembayaran |
| `PAYMENT_TIMEOUT_SECONDS` | Tidak | `10` | Batas waktu request ke gateway |
| `LOG_LEVEL` | Tidak | `INFO` | Tingkat verbositas log |

### Bukti

Pengujian dilakukan di dalam *virtual environment* (`.venv`) dengan nilai konfigurasi *dummy* yang diberikan lewat *environment variable* (bukan ditulis di kode), pada 20 Desember 2026. Hasilnya: aplikasi menyala dan berhenti dengan kode keluar `0`. Log koneksi database hanya menampilkan `localhost:5432/orders`, tanpa username dan password.

![Hasil menjalankan fixed_app.py dengan konfigurasi lengkap](bukti/Bukti-fixed_app.png)

### Analisis hasil pengujian di WSL Ubuntu

Setelah uji awal di macOS, kami menjalankan `fixed_app.py` dari commit `8711d58` di WSL 2 pada 20 Desember 2026. Kami ingin memastikan aplikasi dapat dijalankan di laptop lain dan melihat responsnya ketika salah satu konfigurasi wajib tidak tersedia.

| Bukti | Pengujian | Hasil |
| :--- | :--- | :--- |
| [TC-01](bukti/01-WSL-Environment.png) | Lingkungan pengujian | Python 3.12.3 berjalan dari `.venv` di Ubuntu 24.04.4 LTS. |
| [TC-02](bukti/02-WSL-Dependencies.png) | Versi dependensi | Kelima paket pada `pip freeze` sesuai dengan `app/requirements.txt`. `pip check` tidak menemukan konflik. |
| [TC-03](bukti/03-WSL-Configuration.png) | Konfigurasi lokal | Git mengabaikan `.env`, `.venv/`, dan `app/test.log`. File `.env.example` dan `.gitignore` tetap terlacak. |
| [TC-04](bukti/04-WSL-Startup-Success.png) | Konfigurasi lengkap | Aplikasi menampilkan `Aplikasi dimulai` dan keluar dengan kode `0`. Log hanya menampilkan `localhost:5432/orders` sebagai tujuan koneksi. |
| [TC-05](bukti/05-WSL-Fail-Fast.png) | Validasi *fail-fast* | Kami menghilangkan `DATABASE_URL`, `PAYMENT_API_KEY`, dan `PAYMENT_GATEWAY_URL` secara bergantian. Setiap percobaan menghasilkan pesan yang menyebut variabel yang hilang dan kode keluar `1`. |
| [TC-06](bukti/06-WSL-Portability.png) | Perubahan `DATABASE_URL` | Tujuan pada log berubah dari `localhost:5432/orders` menjadi `127.0.0.1:5433/orders_test`. Kedua proses keluar dengan kode `0` dan `git diff` tidak menunjukkan perubahan pada `fixed_app.py`. |

Pada **Factor II (Dependencies)**, kami dapat memasang versi paket yang sama di lingkungan Python terpisah. Pada **Factor III (Config)**, hasil TC-05 dan TC-06 menunjukkan perbedaan antara konfigurasi yang hilang dan nilai konfigurasi yang berubah. Aplikasi berhenti saat variabel wajib tidak tersedia, tetapi tetap dapat dijalankan ketika alamat tujuan diganti tanpa menyunting kode.

Pengujian ini menggunakan nilai *dummy*. Pesan `Menghubungkan ke database` hanya menunjukkan alamat yang dibaca aplikasi. Pengujian belum mencakup koneksi PostgreSQL maupun pengiriman notifikasi ke *payment gateway*.

### Kesimpulan

`bad_app.py` melanggar tiga faktor sekaligus: path lokal developer (Codebase), dependency yang tidak dideklarasikan (Dependencies), serta kredensial dan endpoint yang di-hardcode (Config). `fixed_app.py` memindahkan konfigurasi ke *environment variable* dengan validasi *fail-fast*, mengunci dependency di `requirements.txt`, dan menghilangkan asumsi path lokal. Tambahan seperti `safe_db_target()` dan log ke `stdout` mencegah kebocoran kredensial lewat log. Hasilnya, satu codebase yang sama bisa dijalankan di laptop mana pun atau server mana pun hanya dengan mengganti nilai konfigurasi.


## Struktur Submission

```
tugas-13-saas-twelve-factor/
├── README.md          # Ringkasan hasil audit
├── AUDIT-TEMPLATE.md   # Isi dan simpan sebagai laporan audit
├── JURNAL.md
├── app/
│   ├── bad_app.py      # JANGAN diubah - bukti "before"
│   ├── fixed_app.py     # Versi perbaikan kalian
│   └── requirements.txt # Dependency dengan versi terkunci (bagian dari perbaikan)
└── bukti/
```

## Rubrik Penilaian (Tugas 13)

| Komponen | Bobot | Kriteria |
|---|---|---|
| Kelengkapan temuan audit | 30% | Semua pelanggaran utama di 3 faktor (Codebase, Dependencies, Config) ditemukan |
| Kualitas perbaikan (`fixed_app.py`) | 35% | Config lewat env var, dependency terkunci versi, tidak ada path hardcoded |
| Kejelasan laporan audit | 20% | Pemetaan pelanggaran → perbaikan jelas dan spesifik |
| Proses & kontribusi kelompok | 15% | `JURNAL.md`, commit history |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya ke AI daftar 12 faktor secara umum untuk orientasi; **tidak boleh** meminta AI menemukan pelanggaran di `bad_app.py` atau menuliskan isi `fixed_app.py` untuk kalian. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- `AUDIT-TEMPLATE.md` wajib menjelaskan **kenapa** menyimpan config di environment variable lebih baik daripada hardcoded — termasuk skenario konkret yang bisa gagal jika prinsip ini dilanggar (mis. kredensial ter-commit ke repo publik — akan dibahas lebih dalam di Tugas 14).
