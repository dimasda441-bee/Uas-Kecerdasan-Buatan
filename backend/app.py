"""Backend Flask: REST API untuk klasifikasi sentimen.

Endpoint:
    GET  /api/health          -> status server & model
    POST /api/predict         -> {text} -> model klasik
    POST /api/llm             -> {text, prompt_type} -> LLM Groq
    POST /api/compare         -> {text} -> klasik + 3 prompt sekaligus
    GET  /api/prompts         -> daftar variasi prompt

Jalankan:
    python backend/app.py            (dari root project)
    python app.py                    (dari folder backend)
API key diambil dari backend/.env (lihat .env.example).
"""

from __future__ import annotations

import os
import sys
from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, jsonify, request
from flask_cors import CORS

BACKEND_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BACKEND_DIR))

import ml_utils  # noqa: E402
from llm import (  # noqa: E402
    LLMError,
    PROMPT_TYPES,
    classify,
    current_model,
    current_provider,
    is_configured,
)
from nlp import preprocess  # noqa: E402

load_dotenv(BACKEND_DIR / ".env")

app = Flask(__name__)
CORS(app)

PIPELINE, CLASSES = ml_utils.load_model()


def _get_json_text() -> str:
    data = request.get_json(silent=True) or {}
    text = (data.get("text") or "").strip()
    if not text:
        raise ValueError("Field 'text' wajib diisi.")
    return text


def _predict_classical(text: str) -> dict:
    if PIPELINE is None:
        raise RuntimeError(
            "Model klasik belum dilatih. Jalankan: python scripts/train_classical.py"
        )
    clean = preprocess(text)
    probs = ml_utils.predict_proba(PIPELINE, [clean])[0]
    classes = list(PIPELINE.classes_)
    idx = int(probs.argmax())
    return {
        "method": "classical",
        "label": classes[idx],
        "confidence": round(float(probs[idx]), 4),
        "scores": {c: round(float(p), 4) for c, p in zip(classes, probs)},
        "clean_text": clean,
    }


@app.get("/")
def index():
    return jsonify(
        {
            "app": "Sentimen API (NLP & LLM)",
            "model_loaded": PIPELINE is not None,
            "llm_configured": is_configured(),
            "endpoints": ["/api/health", "/api/predict", "/api/llm", "/api/compare", "/api/prompts"],
        }
    )


@app.get("/api/health")
def health():
    return jsonify(
        {
            "status": "ok",
            "model_loaded": PIPELINE is not None,
            "classes": list(CLASSES) if CLASSES else ml_utils.LABELS,
            "llm_configured": is_configured(),
            "llm_provider": current_provider(),
            "llm_model": current_model(),
            "prompt_types": PROMPT_TYPES,
        }
    )


@app.get("/api/prompts")
def prompts():
    return jsonify({"prompt_types": PROMPT_TYPES})


@app.post("/api/predict")
def predict():
    try:
        text = _get_json_text()
        return jsonify(_predict_classical(text))
    except ValueError as exc:
        return jsonify({"error": str(exc)}), 400
    except RuntimeError as exc:
        return jsonify({"error": str(exc)}), 503


@app.post("/api/llm")
def llm_endpoint():
    try:
        data = request.get_json(silent=True) or {}
        text = _get_json_text()
        prompt_type = data.get("prompt_type", "zero_shot")
        if prompt_type not in PROMPT_TYPES:
            return jsonify({"error": f"prompt_type harus salah satu {PROMPT_TYPES}"}), 400
        result = classify(text, prompt_type)
        return jsonify({"method": "llm", **result})
    except ValueError as exc:
        return jsonify({"error": str(exc)}), 400
    except LLMError as exc:
        return jsonify({"error": str(exc)}), 502


@app.post("/api/compare")
def compare():
    try:
        text = _get_json_text()
        out = {"text": text, "results": []}
        out["results"].append(_predict_classical(text))
        for pt in PROMPT_TYPES:
            try:
                out["results"].append({"method": "llm", **classify(text, pt)})
            except LLMError as exc:
                out["results"].append(
                    {"method": "llm", "prompt_type": pt, "error": str(exc)}
                )
        return jsonify(out)
    except ValueError as exc:
        return jsonify({"error": str(exc)}), 400
    except RuntimeError as exc:
        return jsonify({"error": str(exc)}), 503


if __name__ == "__main__":
    port = int(os.getenv("PORT", "5000"))
    app.run(host="0.0.0.0", port=port, debug=False)
