"""Klien LLM untuk klasifikasi sentimen.

Mendukung dua provider (pilih lewat env LLM_PROVIDER, atau otomatis):
- gemini : Google Gemini API (REST, tanpa SDK tambahan) -> GEMINI_API_KEY
- groq   : Groq API (SDK `groq`)                        -> GROQ_API_KEY

Bila LLM_PROVIDER tidak diisi, prioritas: GEMINI_API_KEY lalu GROQ_API_KEY.
"""

from __future__ import annotations

import json
import os
import re
import urllib.error
import urllib.request

from .prompts import PROMPT_TYPES, build_messages

DEFAULT_GROQ_MODEL = "openai/gpt-oss-120b"
DEFAULT_GEMINI_MODEL = "gemini-3.5-flash-lite"

_LABEL_PATTERNS = [
    ("positif", re.compile(r"\bpositif\b", re.IGNORECASE)),
    ("negatif", re.compile(r"\bnegatif\b", re.IGNORECASE)),
    ("netral", re.compile(r"\bnetral\b", re.IGNORECASE)),
]


class LLMError(RuntimeError):
    pass


def _provider() -> str:
    p = os.getenv("LLM_PROVIDER", "").strip().lower()
    if p in ("gemini", "groq"):
        return p
    if _gemini_key() or os.getenv("GOOGLE_API_KEY"):
        return "gemini"
    if os.getenv("GROQ_API_KEY"):
        return "groq"
    return "gemini"


def _gemini_key() -> str | None:
    return os.getenv("GEMINI_API_KEY") or os.getenv("GOOGLE_API_KEY")


def _groq_key() -> str | None:
    return os.getenv("GROQ_API_KEY")


def _key_ok(key: str | None) -> bool:
    return bool(key) and not key.startswith("isi_") and not key.startswith("your_")


def current_provider() -> str:
    return _provider()


def current_model() -> str:
    if _provider() == "gemini":
        return os.getenv("GEMINI_MODEL", DEFAULT_GEMINI_MODEL)
    return os.getenv("GROQ_MODEL", DEFAULT_GROQ_MODEL)


def is_configured() -> bool:
    if _provider() == "gemini":
        return _key_ok(_gemini_key())
    return _key_ok(_groq_key())


def parse_label(text: str | None) -> str | None:
    """Ambil label dari keluaran LLM (JSON dulu, lalu keyword)."""
    if not text:
        return None

    match = re.search(r"\{.*\}", text, re.DOTALL)
    if match:
        try:
            data = json.loads(match.group(0))
            label = str(data.get("label", "")).strip().lower()
            if label in {"positif", "netral", "negatif"}:
                return label
        except (json.JSONDecodeError, AttributeError):
            pass

    for label, pattern in _LABEL_PATTERNS:
        if pattern.search(text):
            return label

    lowered = text.lower()
    for label, pattern in _LABEL_PATTERNS:
        if label in lowered:
            return label
    return None


def parse_reasoning(text: str | None) -> str | None:
    if not text:
        return None
    match = re.search(r"\{.*\}", text, re.DOTALL)
    if match:
        try:
            data = json.loads(match.group(0))
            reason = data.get("alasan") or data.get("reason")
            if reason:
                return str(reason).strip()
        except (json.JSONDecodeError, AttributeError):
            pass
    return None


def _call_groq(messages: list[dict]) -> str:
    key = _groq_key()
    if not _key_ok(key):
        raise LLMError(
            "GROQ_API_KEY belum diset. Isi di backend/.env "
            "(ambil di https://console.groq.com/keys)."
        )
    try:
        from groq import Groq
    except ImportError as exc:
        raise LLMError("Paket 'groq' belum terpasang. Jalankan: pip install groq") from exc

    client = Groq(api_key=key)
    try:
        completion = client.chat.completions.create(
            model=current_model(),
            messages=messages,
            temperature=0,
            max_tokens=256,
        )
    except Exception as exc:  # noqa: BLE001
        raise LLMError(f"Gagal memanggil Groq API: {exc}") from exc
    return (completion.choices[0].message.content or "").strip()


def _call_gemini(messages: list[dict]) -> str:
    key = _gemini_key()
    if not _key_ok(key):
        raise LLMError(
            "GEMINI_API_KEY belum diset. Isi di backend/.env "
            "(ambil di https://aistudio.google.com/app/apikey)."
        )

    system_text = "\n\n".join(m["content"] for m in messages if m["role"] == "system")
    user_texts = [m["content"] for m in messages if m["role"] != "system"]
    contents = [{"role": "user", "parts": [{"text": t} for t in user_texts]}]

    payload: dict = {
        "contents": contents,
        "generationConfig": {"temperature": 0, "maxOutputTokens": 256},
    }
    if system_text:
        payload["system_instruction"] = {"parts": [{"text": system_text}]}

    model = current_model()
    url = (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model}:generateContent?key={key}"
    )
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            data = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="ignore")
        raise LLMError(f"Gemini API error {exc.code}: {body[:400]}") from exc
    except Exception as exc:  # noqa: BLE001
        raise LLMError(f"Gagal memanggil Gemini API: {exc}") from exc

    try:
        parts = data["candidates"][0]["content"]["parts"]
        return "".join(p.get("text", "") for p in parts).strip()
    except (KeyError, IndexError) as exc:
        raise LLMError(f"Respons Gemini tidak terduga: {str(data)[:300]}") from exc


def classify(text: str, prompt_type: str = "zero_shot") -> dict:
    """Klasifikasikan `text` memakai LLM aktif. Return dict hasil."""
    if prompt_type not in PROMPT_TYPES:
        raise ValueError(f"prompt_type harus salah satu dari {PROMPT_TYPES}")

    messages = build_messages(text, prompt_type)
    provider = _provider()
    content = _call_gemini(messages) if provider == "gemini" else _call_groq(messages)

    label = parse_label(content)
    if label is None:
        raise LLMError(f"Label tidak terdeteksi pada keluaran LLM: {content!r}")

    return {
        "label": label,
        "reasoning": parse_reasoning(content),
        "raw": content,
        "prompt_type": prompt_type,
        "model": current_model(),
        "provider": provider,
    }
