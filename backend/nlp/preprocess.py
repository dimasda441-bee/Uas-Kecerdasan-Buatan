"""Pipeline preprocessing teks Bahasa Indonesia untuk analisis sentimen.

Tahapan:
1. Cleaning (URL, mention, hashtag, HTML, angka, emoji, karakter berulang)
2. Case folding (lowercase)
3. Normalisasi slang (kamus `slang_dict`)
4. Tokenisasi
5. Stopword removal (Sastrawi), dengan pengecualian kata negasi
6. Stemming (Sastrawi)

Modul ini dipakai baik saat training maupun saat inference di backend,
sehingga distribusi fitur tetap konsisten.
"""

from __future__ import annotations

import re

from Sastrawi.Stemmer.StemmerFactory import StemmerFactory
from Sastrawi.StopWordRemover.StopWordRemoverFactory import (
    StopWordRemoverFactory,
)

from .slang_dict import NEGATION_WORDS, normalize_slang

_URL_RE = re.compile(r"https?://\S+|www\.\S+")
_MENTION_RE = re.compile(r"@\w+")
_HASHTAG_RE = re.compile(r"#\w+")
_HTML_RE = re.compile(r"<.*?>")
_NON_ALPHA_RE = re.compile(r"[^a-z\s]")
_WHITESPACE_RE = re.compile(r"\s+")
_REPEATED_CHAR_RE = re.compile(r"(.)\1{2,}")  # 3+ karakter sama -> 1
_TOKEN_RE = re.compile(r"[a-z]+")

_stemmer = StemmerFactory().create_stemmer()
_stopword = StopWordRemoverFactory().create_stop_word_remover()


def _basic_clean(text: str) -> str:
    text = str(text).lower()
    text = _URL_RE.sub(" ", text)
    text = _MENTION_RE.sub(" ", text)
    text = _HASHTAG_RE.sub(" ", text)
    text = _HTML_RE.sub(" ", text)
    text = _REPEATED_CHAR_RE.sub(r"\1", text)
    text = _NON_ALPHA_RE.sub(" ", text)
    text = _WHITESPACE_RE.sub(" ", text).strip()
    return text


def _tokenize(text: str) -> list[str]:
    return _TOKEN_RE.findall(text)


def _remove_stopwords(tokens: list[str]) -> list[str]:
    kept: list[str] = []
    for tok in tokens:
        if tok in NEGATION_WORDS:
            kept.append(tok)
            continue
        if _stopword.remove(tok) == "":
            continue
        kept.append(tok)
    return kept


def _stem(tokens: list[str]) -> list[str]:
    return [_stemmer.stem(tok) for tok in tokens]


def preprocess(text: str, use_stemming: bool = True) -> str:
    """Kembalikan teks bersih siap dipakai sebagai fitur.

    Parameters
    ----------
    text : str
        Teks mentah.
    use_stemming : bool
        Aktifkan stemming Sastrawi (lebih lambat namun lebih rapi).
    """
    if text is None:
        return ""

    cleaned = _basic_clean(text)
    tokens = _tokenize(cleaned)
    tokens = normalize_slang(tokens)
    tokens = _remove_stopwords(tokens)
    if use_stemming:
        tokens = _stem(tokens)
    return " ".join(t for t in tokens if t)
