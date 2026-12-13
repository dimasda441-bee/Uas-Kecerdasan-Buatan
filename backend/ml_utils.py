"""Utilitas bersama: pemuatan dataset, pemetaan label, simpan/muat model."""

from __future__ import annotations

import json
import pickle
from pathlib import Path

import numpy as np
import pandas as pd

BACKEND_DIR = Path(__file__).resolve().parent
PROJECT_DIR = BACKEND_DIR.parent
MODEL_DIR = BACKEND_DIR / "model"
MODEL_PATH = MODEL_DIR / "sentiment_model.pkl"
META_PATH = MODEL_DIR / "model_meta.json"

TEXT_CANDIDATES = ["review", "ulasan", "text", "clean_text", "content", "message", "komentar"]
LABEL_CANDIDATES = ["target", "label", "sentiment", "sentimen", "rating", "bintang"]

LABELS = ["negatif", "netral", "positif"]


def _find_column(df: pd.DataFrame, candidates) -> str | None:
    lower = {c.lower(): c for c in df.columns}
    for cand in candidates:
        if cand in lower:
            return lower[cand]
    return None


def _rating_to_label(value) -> str | None:
    try:
        num = float(value)
    except (TypeError, ValueError):
        return None
    if num <= 2:
        return "negatif"
    if num == 3:
        return "netral"
    return "positif"


def _string_to_label(value) -> str | None:
    text = str(value).strip().lower()
    if text.startswith("pos"):
        return "positif"
    if text.startswith("neg"):
        return "negatif"
    if text.startswith("neu") or text.startswith("net"):
        return "netral"
    if text in {"1", "2", "3", "4", "5"}:
        return _rating_to_label(text)
    return None


def load_dataframe(path: str | Path) -> pd.DataFrame:
    """Muat dataset dan normalisasi menjadi kolom `text` dan `label`."""
    path = Path(path)
    if not path.exists():
        raise FileNotFoundError(f"Dataset tidak ditemukan: {path}")

    df = pd.read_csv(path)
    text_col = _find_column(df, TEXT_CANDIDATES)
    label_col = _find_column(df, LABEL_CANDIDATES)

    if text_col is None or label_col is None:
        raise ValueError(
            f"Kolom teks/label tidak terdeteksi pada {path.name}. "
            f"Kolom tersedia: {list(df.columns)}"
        )

    out = df[[text_col, label_col]].rename(columns={text_col: "text", label_col: "raw_label"})
    out = out.dropna(subset=["text"])

    def to_label(v):
        if pd.isna(v):
            return None
        return _string_to_label(v) or _rating_to_label(v)

    out["label"] = out["raw_label"].map(to_label)
    out = out.dropna(subset=["label"])
    out = out[out["text"].astype(str).str.strip() != ""]
    return out[["text", "label"]].reset_index(drop=True)


def save_model(pipeline, classes, extra: dict | None = None) -> None:
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    with open(MODEL_PATH, "wb") as f:
        pickle.dump({"pipeline": pipeline, "classes": list(classes)}, f)
    meta = {"classes": list(classes)}
    if extra:
        meta.update(extra)
    with open(META_PATH, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)


def load_model():
    """Return (pipeline, classes) atau (None, None) bila belum dilatih."""
    if not MODEL_PATH.exists():
        return None, None
    with open(MODEL_PATH, "rb") as f:
        bundle = pickle.load(f)
    return bundle["pipeline"], bundle.get("classes", LABELS)


def _softmax(scores: np.ndarray) -> np.ndarray:
    scores = scores - np.max(scores, axis=1, keepdims=True)
    exp = np.exp(scores)
    return exp / np.sum(exp, axis=1, keepdims=True)


def predict_proba(pipeline, texts: list[str]) -> np.ndarray:
    """Probabilitas per kelas (aligned dengan `pipeline.classes_`)."""
    if hasattr(pipeline, "predict_proba"):
        return pipeline.predict_proba(texts)

    scores = pipeline.decision_function(texts)
    if scores.ndim == 1:
        scores = np.column_stack([-scores, scores])
    return _softmax(scores)
