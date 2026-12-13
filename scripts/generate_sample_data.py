"""Membuat dataset contoh kecil untuk menguji pipeline end-to-end.

Dataset ASLI (Kaggle "Tokopedia Reviews") tetap yang dipakai di laporan.
File ini hanya agar repo bisa langsung dijalankan tanpa menunggu unduhan.

Jalankan:
    python scripts/generate_sample_data.py
Output: data/raw/sample_reviews.csv (kolom: review, target)
"""

from __future__ import annotations

import random
from pathlib import Path

import pandas as pd

random.seed(42)

POS_OPEN = [
    "Barang bagus banget", "Kualitas mantap", "Sesuai deskripsi",
    "Packing rapi", "Pengiriman cepat", "Seller ramah",
    "Harga murah", "Produk original", "Puass banget", "Recommended seller",
    "Barang sesuai foto", "Mantul pokoknya", "Pelayanan cepat",
    "Bahan tebal berkualitas", "Worth it banget",
]
POS_CLOSE = [
    "makasih kak", "sangat memuaskan", "akan beli lagi", "top banget",
    "tidak menyesal beli di sini", "sip lah", "keren", "kece parah",
    "amanah", "responsif", "oke sekali", "sesuai ekspektasi",
]

NEG_OPEN = [
    "Barang rusak", "Pengiriman lama banget", "Packing asal-asalan",
    "Barang tidak sesuai", "Kecewa berat", "Seller tidak responsif",
    "Produk palsu", "Kualitas jelek", "Barang kurang lengkap",
    "Warna tidak cocok", "Ukuran meleset", "Kondisi penyok",
    "Sudah lama tidak sampai", "Zonk banget", "Pelayanan buruk",
]
NEG_CLOSE = [
    "uang jadi sia-sia", "jangan beli di sini", "menyesal beli",
    "gak sesuai harapan", "parah sih", "kemasan bocor",
    "minta refund susah", "chat tidak dibalas", "tipu-tipu",
    "lama prosesnya", "banyak minusnya", "sangat mengecewakan",
]

NEU_OPEN = [
    "Barang sampai", "Paket diterima", "Sudah dibuka",
    "Sesuai pesanan", "Barang lumayan", "Pengiriman standar",
    "Cukup baik", "Biasa saja", "Produk sesuai harga",
    "Kondisi normal", "Respon toko biasa", "Barang berfungsi",
]
NEU_CLOSE = [
    "belum dicoba", "akan dipakai nanti", "biasa aja", "standar lah",
    "cepat sampai juga", "oke lah", "cukup", "begitulah",
    "belum tahu kualitasnya", "sama seperti toko lain", "sesuai" ,
]

FILLER = ["", " kak", " gan", " min", " banget", " ya", " semua"]


def build(opens, closes, n):
    rows = []
    for _ in range(n):
        text = f"{random.choice(opens)} {random.choice(closes)}{random.choice(FILLER)}".strip()
        rows.append(text)
    return rows


def main():
    rows = []
    rows += [{"review": t, "target": "positif"} for t in build(POS_OPEN, POS_CLOSE, 150)]
    rows += [{"review": t, "target": "negatif"} for t in build(NEG_OPEN, NEG_CLOSE, 150)]
    rows += [{"review": t, "target": "netral"} for t in build(NEU_OPEN, NEU_CLOSE, 150)]

    random.shuffle(rows)
    out = Path(__file__).resolve().parents[1] / "data" / "raw" / "sample_reviews.csv"
    out.parent.mkdir(parents=True, exist_ok=True)
    pd.DataFrame(rows).to_csv(out, index=False)
    print(f"[ok] {len(rows)} baris -> {out}")


if __name__ == "__main__":
    main()
