"""Definisi 3 variasi prompt untuk analisis sentimen (untuk dibandingkan).

Variasi:
- zero_shot : instruksi langsung tanpa contoh
- few_shot  : menyertakan beberapa contoh berlabel
- cot       : role + chain-of-thought, output JSON {label, alasan}

Semua fungsi mengembalikan `messages` siap kirim ke Groq (format chat).
"""

from __future__ import annotations

PROMPT_TYPES = ["zero_shot", "few_shot", "cot"]

LABEL_SPACE = "positif, netral, negatif"

_FEW_SHOT_EXAMPLES = [
    ("Barang bagus banget, packing rapi, pengiriman cepat. Recommended!",
     "positif"),
    ("Barang rusak saat sampai, seller tidak membalas chat, sangat kecewa.",
     "negatif"),
    ("Paket sudah diterima, belum dicoba, semoga awet.",
     "netral"),
]

_SYSTEM = (
    "Kamu adalah analis sentimen ulasan produk berbahasa Indonesia yang teliti. "
    "Tugasmu mengklasifikasikan sentimen sebuah ulasan ke salah satu label: "
    f"{LABEL_SPACE}."
)


def _zero_shot(text: str) -> list[dict]:
    return [
        {"role": "system", "content": _SYSTEM},
        {
            "role": "user",
            "content": (
                "Tentukan sentimen ulasan berikut.\n"
                f"Ulasan: \"{text}\"\n\n"
                f"Jawab HANYA dengan satu kata label: {LABEL_SPACE}."
            ),
        },
    ]


def _few_shot(text: str) -> list[dict]:
    examples = "\n".join(
        f'- Ulasan: "{t}"\n  Sentimen: {label}' for t, label in _FEW_SHOT_EXAMPLES
    )
    return [
        {"role": "system", "content": _SYSTEM},
        {
            "role": "user",
            "content": (
                "Berikut beberapa contoh:\n"
                f"{examples}\n\n"
                "Sekarang klasifikasikan ulasan ini.\n"
                f'Ulasan: "{text}"\n\n'
                f"Jawab HANYA dengan satu kata label: {LABEL_SPACE}."
            ),
        },
    ]


def _cot(text: str) -> list[dict]:
    return [
        {
            "role": "system",
            "content": (
                _SYSTEM + " Uraikan alasan secara singkat, lalu simpulkan."
            ),
        },
        {
            "role": "user",
            "content": (
                f'Ulasan: "{text}"\n\n'
                "Langkah: (1) sebutkan kata/frasa kunci, (2) tentukan apakah "
                "cenderung memuji, mengeluh, atau netral, (3) beri label akhir.\n"
                "Keluarkan dalam format JSON valid, TANPA teks lain:\n"
                '{"alasan": "<ringkasan singkat>", "label": "<positif|netral|negatif>"}'
            ),
        },
    ]


_BUILDERS = {"zero_shot": _zero_shot, "few_shot": _few_shot, "cot": _cot}


def build_messages(text: str, prompt_type: str) -> list[dict]:
    if prompt_type not in _BUILDERS:
        raise ValueError(
            f"prompt_type tidak dikenal: {prompt_type}. Pilih dari {PROMPT_TYPES}"
        )
    return _BUILDERS[prompt_type](text)
