"""Kamus normalisasi slang / singkatan Bahasa Indonesia.

Kamus ini memetakan kata tidak baku (slang, singkatan obrolan, typo umum)
ke bentuk baku agar hasil tokenisasi & TF-IDF lebih konsisten.

Silakan tambah entri sesuai domain dataset (mis. ulasan e-commerce).
"""

SLANG_DICT = {
    # umum
    "gak": "tidak", "ga": "tidak", "gk": "tidak", "g": "tidak",
    "enggak": "tidak", "engga": "tidak", "tdk": "tidak", "tak": "tidak",
    "gada": "tidak ada", "gabisa": "tidak bisa", "gabakal": "tidak akan",
    "bgt": "banget", "bngt": "banget", "bgttt": "banget", "bangettt": "banget",
    "yg": "yang", "dgn": "dengan", "utk": "untuk", "u/": "untuk",
    "krn": "karena", "karna": "karena", "kalo": "kalau", "klo": "kalau",
    "kl": "kalau", "jd": "jadi", "jdinya": "jadinya", "udh": "sudah",
    "udah": "sudah", "sdh": "sudah", "dah": "sudah", "blm": "belum",
    "blum": "belum", "bkn": "bukan", "dr": "dari", "dri": "dari",
    "spt": "seperti", "sperti": "seperti", "sprt": "seperti",
    "aja": "saja", "aj": "saja", "doang": "saja", "cuma": "hanya",
    "trs": "terus", "trus": "terus", "lg": "lagi", "lgi": "lagi",
    "sm": "sama", "sma": "sama", "dpt": "dapat", "dapet": "dapat",
    "bgs": "bagus", "bgus": "bagus", "bagusss": "bagus",
    "jlk": "jelek", "jlek": "jelek", "ancur": "rusak", "rusak": "rusak",
    "brg": "barang", "brng": "barang", "brgnya": "barangnya",
    "hrg": "harga", "hrga": "harga", "ongkir": "ongkos kirim",
    "pengiriman": "kirim", "dikirim": "kirim", "mengirim": "kirim",
    "packing": "kemasan", "packaging": "kemasan", "bubblewrap": "bubble wrap",
    "sllr": "seller", "sellernya": "seller", "olshop": "toko online",
    "trx": "transaksi", "transaksinya": "transaksi",
    "mantul": "mantap betul", "mantab": "mantap", "mantep": "mantap",
    "keren": "bagus", "kece": "bagus", "wow": "bagus",
    "sip": "bagus", "sipp": "bagus", "oke": "bagus", "ok": "bagus",
    "okeh": "bagus", "okay": "bagus", "nice": "bagus",
    "parah": "buruk", "jelek": "buruk", "zonk": "kecewa",
    "kecewa": "kecewa", "nyesel": "menyesal", "nyesal": "menyesal",
    "lama": "lama", "lamaa": "lama", "lelet": "lambat", "lemot": "lambat",
    "cepet": "cepat", "cpt": "cepat", "cepetan": "cepat",
    "puas": "puas", "puass": "puas", "murah": "murah",
    "mahal": "mahal", "mahalny": "mahal", "worth": "layak",
    "rekomendasi": "rekomendasi", "recomended": "rekomendasi",
    "rekomen": "rekomendasi", "recomen": "rekomendasi",
    "sy": "saya", "gw": "saya", "gue": "saya", "gua": "saya", "ane": "saya",
    "lo": "kamu", "lu": "kamu", "loe": "kamu", "km": "kamu", "kmu": "kamu",
    "org": "orang", "orgnya": "orangnya", "yg": "yang",
    "bngt": "banget", "bnyk": "banyak", "byk": "banyak", "banyakk": "banyak",
    "dikit": "sedikit", "dkit": "sedikit", "sdikit": "sedikit",
    "smoga": "semoga", "moga": "semoga", "gmn": "bagaimana", "gimana": "bagaimana",
    "knp": "kenapa", "knapa": "kenapa", "kpn": "kapan",
    "hrs": "harus", "hrus": "harus", "bs": "bisa", "bsa": "bisa",
    "mksh": "terima kasih", "makasih": "terima kasih", "makasi": "terima kasih",
    "thx": "terima kasih", "thanks": "terima kasih", "tq": "terima kasih",
    "trims": "terima kasih", "syukur": "syukur",
    "d": "di", "ke": "ke", "jg": "juga", "jga": "juga",
    "tp": "tetapi", "tapi": "tetapi", "tpi": "tetapi",
    "pdhl": "padahal", "pdahal": "padahal",
    "krja": "kerja", "kerjanya": "kerja", "pelayanan": "layanan",
    "plngan": "pelayanan", "cs": "customer service",
    "no": "nomor", "nmr": "nomor", "telp": "telepon", "tlp": "telepon",
    "b": "bisa", "gpp": "tidak apa-apa", "gapapa": "tidak apa-apa",
    "bgtu": "begitu", "gitu": "begitu", "gni": "begini", "gini": "begini",
}

NEGATION_WORDS = {"tidak", "bukan", "jangan", "belum", "kurang", "tanpa"}


def normalize_slang(tokens):
    """Ganti token slang dengan bentuk baku (token-level)."""
    return [SLANG_DICT.get(tok, tok) for tok in tokens]
