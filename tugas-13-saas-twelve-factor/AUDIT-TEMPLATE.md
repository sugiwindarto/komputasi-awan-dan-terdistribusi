# Laporan Audit Twelve-Factor App — `bad_app.py`

**Kelompok:** Sugi-Salman-Jingga

## Factor I — Codebase

**Temuan:** [apakah ada masalah terkait satu codebase/version control di sini atau di alur kerja kelompok kalian sendiri?]

### Kode `app/bad_app.py`
1. Penggunaan path absolut lokal `/Users/developer-a/foodgo/logs/app.log` membuat codebase tidak portable saat dijalankan di mesin atau server lain karena absolut pada perangkat milik satu orang 

### Alur Kerja Kelompok
1. Jika anggota kelompok menyalin folder proyek secara manual tidak menggunakan git satu repositori dan menyimpan kode di branch/folder berbeda secara permanen, bahkan tidak sengaja meng-commit file lokal rahasia seperti ( `.env`, `.venv/`, `__pycache__/`, dan `*.log`).

**Perbaikan:**
1. Menggunakan **satu repositori Git tunggal** yang melacak kode sumber aplikasi untuk semua lingkungan (*local*, *staging*, dan *production*); perbedaan antar-lingkungan diatur melalui konfigurasi (*environment variable*), bukan lewat salinan kode berbeda.
2. Menambahkan file **`.gitignore`** agar file lokal dan rahasia (`.env`, `.venv/`, `venv/`, `__pycache__/`, `*.pyc`, `*.log`) tidak ikut masuk ke *version control*.
3. Menghapus asumsi path lokal developer di dalam kode sehingga satu codebase dapat langsung di-*deploy* ke sistem operasi atau server mana pun.

## Factor II — Dependencies

**Temuan:** [dependency apa yang dipakai tapi tidak dideklarasikan/dikunci versinya?]

**Perbaikan:** [tunjukkan isi `requirements.txt` yang kalian buat, dengan versi terkunci]

## Factor III — Config

**Temuan 1:** [kredensial/endpoint apa yang hardcoded?]
**Perbaikan 1:** [bagaimana caranya lewat environment variable]

**Temuan 2:** [path lokal apa yang hardcoded?]
**Perbaikan 2:** [...]

## Ringkasan Perubahan di `fixed_app.py`

[Daftar singkat semua perubahan dibanding `bad_app.py`]
