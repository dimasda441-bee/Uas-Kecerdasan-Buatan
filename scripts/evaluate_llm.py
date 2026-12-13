"""Mengevaluasi & membandingkan model klasik vs 3 variasi prompt LLM.

Memakai test split yang sama (data/processed/test_split.csv, dihasilkan oleh
train_classical.py) sehingga perbandingan adil.

Contoh:
    python scripts/evaluate_llm.py --limit 100 --sleep 2

Catatan: butuh GROQ_API_KEY di backend/.env. Karena free tier Groq ~30 req/menit,
`--sleep` default 2 detik menjaga agar tidak kena rate limit.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from dotenv import load_dotenv
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / "backend"))

import ml_utils  # noqa: E402
from llm import LLMError, PROMPT_TYPES, classify, is_configured  # noqa: E402

EVAL_DIR = PROJECT / "evaluation"
PROCESSED_DIR = PROJECT / "data" / "processed"
LABELS = ml_utils.LABELS


def compute_metrics(y_true, y_pred, labels) -> dict:
    return {
        "accuracy": round(accuracy_score(y_true, y_pred), 4),
        "precision_macro": round(
            precision_score(y_true, y_pred, average="macro", zero_division=0), 4
        ),
        "recall_macro": round(
            recall_score(y_true, y_pred, average="macro", zero_division=0), 4
        ),
        "f1_macro": round(f1_score(y_true, y_pred, average="macro", zero_division=0), 4),
    }


def classify_with_retry(text, prompt_type, retries=3):
    for attempt in range(retries):
        try:
            return classify(text, prompt_type)
        except LLMError as exc:
            if attempt == retries - 1:
                raise
            time.sleep(2 ** (attempt + 2))
    raise LLMError("retry habis")


def plot_confusion(y_true, y_pred, labels, title, out_path):
    cm = confusion_matrix(y_true, y_pred, labels=labels)
    plt.figure(figsize=(5.5, 4.5))
    sns.heatmap(cm, annot=True, fmt="d", cmap="Greens",
                xticklabels=labels, yticklabels=labels)
    plt.xlabel("Prediksi")
    plt.ylabel("Aktual")
    plt.title(title)
    plt.tight_layout()
    plt.savefig(out_path, dpi=150)
    plt.close()


def main() -> None:
    load_dotenv(PROJECT / "backend" / ".env")

    parser = argparse.ArgumentParser()
    parser.add_argument("--limit", type=int, default=100, help="Jumlah sampel test")
    parser.add_argument("--sleep", type=float, default=2.0, help="Jeda antar request (detik)")
    parser.add_argument("--test", default=str(PROCESSED_DIR / "test_split.csv"))
    args = parser.parse_args()

    if not is_configured():
        print("[error] GROQ_API_KEY belum diset di backend/.env. Lihat backend/.env.example.")
        sys.exit(1)

    test_path = Path(args.test)
    if not test_path.exists():
        print(f"[error] {test_path} tidak ada. Jalankan dulu: python scripts/train_classical.py")
        sys.exit(1)

    df = pd.read_csv(test_path).dropna(subset=["label"])
    if args.limit and args.limit < len(df):
        from sklearn.model_selection import train_test_split

        _, df = train_test_split(
            df, test_size=args.limit, stratify=df["label"], random_state=42
        )
        df = df.reset_index(drop=True)
    y_true = df["label"].tolist()
    print(f"[data] evaluasi pada {len(df)} sampel test")

    summary_rows = []
    reports = []

    # --- Model klasik (untuk pembanding) ---
    pipeline, classes = ml_utils.load_model()
    if pipeline is not None:
        y_pred = pipeline.predict(df["clean_text"].tolist())
        metrics = compute_metrics(y_true, y_pred, LABELS)
        metrics["method"] = "Klasik (TF-IDF)"
        summary_rows.append(metrics)
        plot_confusion(y_true, y_pred, LABELS, "Klasik (TF-IDF)",
                       EVAL_DIR / "cm_classical.png")
        reports.append("=== Klasik (TF-IDF) ===\n" +
                       classification_report(y_true, y_pred, labels=LABELS, digits=4))
        print(f"[klasik] {metrics}")

    # --- LLM: 3 variasi prompt ---
    for prompt_type in PROMPT_TYPES:
        preds, failed = [], 0
        print(f"\n[llm] menjalankan prompt '{prompt_type}' ...")
        for i, text in enumerate(df["text"].tolist(), 1):
            try:
                result = classify_with_retry(text, prompt_type)
                preds.append(result["label"])
            except LLMError as exc:
                failed += 1
                preds.append("netral")  # fallback netral bila gagal
                print(f"   ! gagal pada sampel {i}: {exc}")
            if i % 10 == 0:
                print(f"   ... {i}/{len(df)}")
            time.sleep(args.sleep)

        metrics = compute_metrics(y_true, preds, LABELS)
        metrics["method"] = f"LLM {prompt_type}"
        summary_rows.append(metrics)
        plot_confusion(y_true, preds, LABELS, f"LLM {prompt_type}",
                       EVAL_DIR / f"cm_llm_{prompt_type}.png")
        reports.append(
            f"=== LLM {prompt_type} (gagal: {failed}/{len(df)}) ===\n" +
            classification_report(y_true, preds, labels=LABELS, digits=4)
        )
        print(f"[llm] {prompt_type}: {metrics} | gagal={failed}")

    # --- Simpan hasil ---
    EVAL_DIR.mkdir(parents=True, exist_ok=True)
    df_summary = pd.DataFrame(summary_rows)[
        ["method", "accuracy", "precision_macro", "recall_macro", "f1_macro"]
    ]
    df_summary.to_csv(EVAL_DIR / "comparison.csv", index=False)
    (EVAL_DIR / "report_llm_comparison.txt").write_text(
        "\n\n".join(reports), encoding="utf-8"
    )
    (EVAL_DIR / "comparison.json").write_text(
        json.dumps(summary_rows, indent=2), encoding="utf-8"
    )

    # Bar chart perbandingan
    methods = df_summary["method"].tolist()
    metrics_list = ["accuracy", "precision_macro", "recall_macro", "f1_macro"]
    x = np.arange(len(methods))
    width = 0.2
    plt.figure(figsize=(10, 5))
    for i, metric in enumerate(metrics_list):
        plt.bar(x + i * width, df_summary[metric], width, label=metric)
    plt.xticks(x + width * 1.5, methods, rotation=15)
    plt.ylim(0, 1.05)
    plt.ylabel("Skor")
    plt.title("Perbandingan Klasik vs LLM (3 Prompt)")
    plt.legend()
    plt.tight_layout()
    plt.savefig(EVAL_DIR / "comparison_bar.png", dpi=150)
    plt.close()

    print("\n[tabel] perbandingan:\n" + df_summary.to_string(index=False))
    print(f"[done] hasil di {EVAL_DIR}")


if __name__ == "__main__":
    main()
