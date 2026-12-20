"""
Tugas 13 - Versi Perbaikan Twelve-Factor App (app/fixed_app.py)
"""

import logging
import os
import sys
from urllib.parse import urlparse

import requests


def get_required_env(name: str) -> str:
    """Ambil environment variable wajib
    Mengembalikan error jika belum diset.
    """
    value = os.getenv(name)
    if not value:
        raise RuntimeError(
            f"Environment variable wajib '{name}' belum diset atau kosong."
        )
    return value


def setup_logger() -> logging.Logger:
    """Konfigurasi logger ke stdout (tidak bergantung pada path disk lokal)."""
    log_level = os.getenv("LOG_LEVEL", "INFO").upper()
    logger = logging.getLogger("foodgo_app")
    if not logger.handlers:
        handler = logging.StreamHandler(sys.stdout)
        formatter = logging.Formatter(
            "%(asctime)s [%(levelname)s] %(name)s: %(message)s"
        )
        handler.setFormatter(formatter)
        logger.addHandler(handler)
    logger.setLevel(getattr(logging, log_level, logging.INFO))
    return logger


def safe_db_target(database_url: str) -> str:
    """Tampilkan host, port, dan nama database tanpa username/password."""
    parsed = urlparse(database_url)
    host = parsed.hostname or "unknown-host"
    port = parsed.port or "default"
    db_name = parsed.path.lstrip("/") or "unknown-db"
    return f"{host}:{port}/{db_name}"


logger = setup_logger()


def kirim_notifikasi_pembayaran(user_id, jumlah):
    """Kirim notifikasi ke payment gateway eksternal menggunakan konfigurasi env."""
    payment_api_key = get_required_env("PAYMENT_API_KEY")
    payment_gateway_url = get_required_env("PAYMENT_GATEWAY_URL")
    timeout_seconds = float(os.getenv("PAYMENT_TIMEOUT_SECONDS", "10"))

    response = requests.post(
        payment_gateway_url,
        headers={"Authorization": f"Bearer {payment_api_key}"},
        json={"user_id": user_id, "jumlah": jumlah},
        timeout=timeout_seconds,
    )
    return response.status_code


def catat_log(pesan: str) -> None:
    """Catat log ke event stream (stdout)."""
    logger.info(pesan)


if __name__ == "__main__":
    try:
        database_url = get_required_env("DATABASE_URL")
        get_required_env("PAYMENT_API_KEY")
        get_required_env("PAYMENT_GATEWAY_URL")
    except RuntimeError as exc:
        logger.error("Konfigurasi tidak lengkap: %s", exc)
        sys.exit(1)

    logger.info("Menghubungkan ke database: %s", safe_db_target(database_url))
    catat_log("Aplikasi dimulai")
