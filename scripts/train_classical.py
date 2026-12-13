"""Melatih & mengevaluasi model klasik (TF-IDF + classifier).

Alur:
1. Muat dataset (default: data/raw/tokopedia_reviews.csv, fallback sample)
2. Preprocessing teks (cache ke data/processed/)
3. Split stratified train/val/test
4. Bandingkan beberapa classifier, pilih terbaik (macro-F1 pada validasi)
5. Latih ulang pada train+val, evaluasi pada test
6. Simpan pipeline ke backend/model/ + laporan & confusion matrix ke evaluation/

Contoh:
    python scripts/train_classical.py --data data/raw/sample_reviews.csv
    python scripts/train_classical.py --data data/raw/tokopedia_reviews.csv
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
import seaborn as sns
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, confusion_matrix, f1_score
from sklearn.model_selection import train_test_split
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline
from sklearn.svm import LinearSVC

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / "backend"))

import ml_utils  # noqa: E402
from nlp import preprocess  # noqa: E402

EVAL_DIR = PROJECT / "evaluation"
PROCESSED_DIR = PROJECT / "data" / "processed"


def resolve_data_path(arg: str | None) -> Path:
    if arg:
        return Path(arg)
    real = PROJECT / "data" / "raw" / "tokopedia_reviews.csv"
    if real.exists():
        return real
    return PROJECT / "data" / "raw" / "sample_reviews.csv"


def load_and_prepare(data_path: Path, use_stemming: bool, force: bool) -> pd.DataFrame:
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    cache = PROCESSED_DIR / f"clean_{data_path.stem}.csv"
    if cache.exists() and not force:
        print(f"[cache] memuat data bersih: {cache}")
        return pd.read_csv(cache)

    df = ml_utils.load_dataframe(data_path)
    print(f"[data] {len(df)} baris | distribusi label:\n{df['label'].value_counts().to_string()}")
    print(f"[prep] preprocessing (stemming={use_stemming}) ...")
    df["clean_text"] = [preprocess(t, use_stemming=use_stemming) for t in df["text"]]
    df = df[df["clean_text"].str.strip() != ""].reset_index(drop=True)
    df.to_csv(cache, index=False)
    print(f"[prep] data bersih disimpan: {cache}")
    return df


def build_candidates() -> dict[str, Pipeline]:
    vec = dict(ngram_range=(1, 2), min_df=2, max_features=200000, sublinear_tf=True)
    return {
        "LogisticRegression": Pipeline(
            [
                ("tfidf", TfidfVectorizer(**vec)),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced")),
            ]
        ),
        "LinearSVC": Pipeline(
            [
                ("tfidf", TfidfVectorizer(**vec)),
                ("clf", LinearSVC(class_weight="balanced")),
            ]
        ),
        "MultinomialNB": Pipeline(
            [("tfidf", TfidfVectorizer(**vec)), ("clf", MultinomialNB())]
        ),
    }


def plot_confusion(y_true, y_pred, labels, title, out_path: Path) -> None:
    cm = confusion_matrix(y_true, y_pred, labels=labels)
    plt.figure(figsize=(5.5, 4.5))
    sns.heatmap(
        cm,
        annot=True,
        fmt="d",
        cmap="Blues",
        xticklabels=labels,
        yticklabels=labels,
    )
    plt.xlabel("Prediksi")
    plt.ylabel("Aktual")
    plt.title(title)
    plt.tight_layout()
    plt.savefig(out_path, dpi=150)
    plt.close()
    print(f"[plot] {out_path}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", default=None, help="Path dataset CSV")
    parser.add_argument("--no-stemming", action="store_true", help="Matikan stemming (lebih cepat)")
    parser.add_argument("--force", action="store_true", help="Abaikan cache data bersih")
    args = parser.parse_args()

    data_path = resolve_data_path(args.data)
    print(f"[data] sumber: {data_path}")
    df = load_and_prepare(data_path, use_stemming=not args.no_stemming, force=args.force)

    labels = [l for l in ml_utils.LABELS if l in set(df["label"])]

    df_tmp, df_test = train_test_split(
        df, test_size=0.15, random_state=42, stratify=df["label"]
    )
    df_train, df_val = train_test_split(
        df_tmp, test_size=0.1765, random_state=42, stratify=df_tmp["label"]  # ~15% dari total
    )

    df_test[["text", "clean_text", "label"]].to_csv(
        PROCESSED_DIR / "test_split.csv", index=False
    )

    X_train, y_train = df_train["clean_text"], df_train["label"]
    X_val, y_val = df_val["clean_text"], df_val["label"]
    X_tmp, y_tmp = df_tmp["clean_text"], df_tmp["label"]
    X_test, y_test = df_test["clean_text"], df_test["label"]

    print("\n[mode] membandingkan classifier (macro-F1 validasi):")
    best_name, best_score, best_model = None, -1.0, None
    for name, model in build_candidates().items():
        model.fit(X_train, y_train)
        score = f1_score(y_val, model.predict(X_val), average="macro")
        print(f"   - {name:20s} macro-F1 = {score:.4f}")
        if score > best_score:
            best_name, best_score, best_model = name, score, model

    print(f"\n[mode] terbaik: {best_name} (val macro-F1={best_score:.4f})")

    # Latih ulang pada train+val untuk hasil akhir
    best_model.fit(X_tmp, y_tmp)
    y_pred = best_model.predict(X_test)

    report = classification_report(y_test, y_pred, digits=4)
    print("\n[eval] classification report (test):\n" + report)

    EVAL_DIR.mkdir(parents=True, exist_ok=True)
    (EVAL_DIR / "report_classical.txt").write_text(
        f"Model terbaik: {best_name}\nVal macro-F1: {best_score:.4f}\n\n{report}",
        encoding="utf-8",
    )
    plot_confusion(
        y_test, y_pred, labels, f"Confusion Matrix - {best_name}",
        EVAL_DIR / "confusion_matrix_classical.png",
    )

    ml_utils.save_model(
        best_model,
        classes=list(best_model.classes_),
        extra={"algorithm": best_name, "val_macro_f1": round(best_score, 4)},
    )
    print(f"[save] model -> {ml_utils.MODEL_PATH}")

    summary = {
        "algorithm": best_name,
        "val_macro_f1": round(best_score, 4),
        "test_macro_f1": round(f1_score(y_test, y_pred, average="macro"), 4),
        "n_train": len(X_tmp),
        "n_test": len(X_test),
    }
    (EVAL_DIR / "summary_classical.json").write_text(
        json.dumps(summary, indent=2), encoding="utf-8"
    )
    print("[done] evaluasi tersimpan di evaluation/")


if __name__ == "__main__":
    main()
