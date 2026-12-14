# Analisis Sentimen Ulasan Berbahasa Indonesia (NLP & LLM)

Project UAS **Kecerdasan Buatan** — Program Studi D3 Manajemen Informatika,
Politeknik Negeri Malang (PDSKU Kediri).

| Nama | NIM |
|------|-----|
| Mochamad Dimas Aditya Putra | 243107030008 |
| Akhmad Abdullah Syakir | 243107030142 |

## Ringkasan

Sistem analisis sentimen ulasan produk **Bahasa Indonesia** yang membandingkan:

1. **Model klasik**: TF-IDF + classifier (Logistic Regression / LinearSVC / Multinomial Naive Bayes).
2. **LLM**: Gemini API (default, gratis) atau Groq — dengan **3 variasi prompt** yang dibandingkan (zero-shot, few-shot, role + chain-of-thought).

Model diimplementasikan sebagai **REST API (Flask)** dan dikonsumsi oleh **aplikasi Android (Flutter)**.

### Inovasi
- Membandingkan model klasik vs LLM **secara kuantitatif pada test set yang sama**, bukan sekadar memakai LLM.
- 3 strategi prompt dibandingkan head-to-head (akurasi, precision/recall/F1) + penilaian kualitatif.
- Aplikasi menampilkan **label, confidence, dan alasan (reasoning)** hasil LLM.
- Preprocessing Bahasa Indonesia: normalisasi slang + Sastrawi (stopword & stemming).

### Permasalahan yang diselesaikan
Pemilik toko/developer sulit memantau ribuan ulasan pelanggan secara manual. Sistem ini
membantu mengklasifikasikan sentimen otomatis sekaligus menunjukkan metode mana
(model klasik vs LLM) yang paling akurat.

### Perbandingan dengan solusi sejenis

| | Proyek ini | [Zahra dkk. (2026)](https://arxiv.org/abs/2605.03439) | [Google Cloud Natural Language](https://docs.cloud.google.com/natural-language/docs/languages) |
|---|---|---|---|
| Bentuk | Aplikasi Android + REST API | Aplikasi web (Gradio) | API komersial |
| Metode | TF-IDF dan LLM (3 prompt) | TF-IDF dan fine-tuning IndoBERT | Model bawaan Google |
| Alasan di balik label | Ada (prompt role + CoT) | Tidak disebut di abstrak | Tidak ada |
| Banding antar metode di aplikasi | Ada | Tidak disebut di abstrak | Tidak ada |

Penelitian Zahra dkk. juga memakai ulasan Tokopedia, tetapi dataset dan pembagian datanya
berbeda, sehingga angka akurasinya tidak bisa dibandingkan langsung dengan proyek ini.

## Dataset

- **Sumber:** Kaggle — *Tokopedia Reviews* oleh `potatokat`
  <https://www.kaggle.com/datasets/potatokat/tokopedia-reviews>
- **Isi:** ±70.000 ulasan produk Bahasa Indonesia (7 kategori), kolom `review` dan
  `target` (Positif/Netral/Negatif berdasarkan rating).
- **Karakteristik:** teks informal (typo, singkatan, slang), kelas tidak seimbang
  (mayoritas positif).

Unduh `master.csv`, lalu simpan sebagai:

```
data/raw/tokopedia_reviews.csv
```

Kolom teks/label dideteksi otomatis (`review`/`text`/`ulasan` dan `target`/`label`/`rating`).
Bila dataset asli belum diunduh, tersedia **data contoh** untuk mencoba pipeline:

```bash
python scripts/generate_sample_data.py   # -> data/raw/sample_reviews.csv
```

## Struktur Repo

```
sentimen-app/
├─ backend/
│  ├─ app.py                 # REST API Flask
│  ├─ ml_utils.py            # util dataset, simpan/muat model, probabilitas
│  ├─ nlp/                   # preprocessing + kamus slang
│  ├─ llm/                   # 3 prompt + klien Gemini/Groq
│  ├─ model/                 # model terlatih (dihasilkan)
│  ├─ requirements.txt
│  └─ .env.example
├─ scripts/
│  ├─ generate_sample_data.py
│  ├─ train_classical.py     # training + evaluasi model klasik
│  └─ evaluate_llm.py        # evaluasi & perbandingan LLM (3 prompt)
├─ data/ (raw & processed)
├─ evaluation/               # confusion matrix, laporan, grafik
├─ android_app/              # aplikasi Flutter
└─ slides/
```

## Cara Menjalankan

### 1. Prasyarat
- Python 3.10+ dan Flutter SDK.

```bash
python -m pip install -r backend/requirements.txt
```

### 2. Siapkan API key LLM (default: Gemini)
Ambil API key gratis di <https://aistudio.google.com/app/apikey>, lalu:

```bash
copy backend\.env.example backend\.env
# edit backend\.env -> isi GEMINI_API_KEY (LLM_PROVIDER=gemini)
```

Provider **Groq** juga didukung: set `LLM_PROVIDER=groq` dan isi `GROQ_API_KEY`
(<https://console.groq.com/keys>).

> API key **hanya di backend** (jangan dimasukkan ke aplikasi Android).

### 3. Training model klasik
```bash
# dengan data contoh
python scripts/generate_sample_data.py
python scripts/train_classical.py --data data/raw/sample_reviews.csv

# dengan dataset asli
python scripts/train_classical.py --data data/raw/tokopedia_reviews.csv
```
Output: `backend/model/sentiment_model.pkl`, laporan & confusion matrix di `evaluation/`,
serta split test `data/processed/test_split.csv`.

### 4. Evaluasi & perbandingan LLM (3 prompt)
```bash
python scripts/evaluate_llm.py --limit 100 --sleep 2
```
Output: `evaluation/comparison.csv`, `comparison_bar.png`, `report_llm_comparison.txt`,
dan confusion matrix per prompt. `--sleep 3` menjaga agar tidak kena rate limit
provider gratis (Gemini/Groq).

### 5. Jalankan backend
```bash
python backend/app.py
# server: http://localhost:5000
```

### 6. Jalankan / build aplikasi Android
```bash
cd android_app
flutter pub get
# Emulator (default 10.0.2.2 = localhost PC):
flutter run
# HP fisik (WiFi sama): oper IP LAN PC
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
# Build APK:
flutter build apk --dart-define=API_BASE_URL=http://192.168.1.10:5000
```
APK di `android_app/build/app/outputs/flutter-apk/app-release.apk`.

## API Endpoints

| Method | Endpoint | Body | Keterangan |
|--------|----------|------|------------|
| GET | `/api/health` | – | status server & model |
| GET | `/api/prompts` | – | daftar variasi prompt |
| POST | `/api/predict` | `{"text": "..."}` | prediksi model klasik |
| POST | `/api/llm` | `{"text": "...", "prompt_type": "zero_shot\|few_shot\|cot"}` | prediksi LLM |
| POST | `/api/compare` | `{"text": "..."}` | klasik + 3 prompt sekaligus |

Contoh:
```bash
curl -X POST http://localhost:5000/api/predict -H "Content-Type: application/json" -d "{\"text\":\"Barang bagus, pengiriman cepat\"}"
```

## Metodologi Evaluasi

- Split **stratified** train/validation/test.
- Model klasik: bandingkan 3 classifier pada validasi (macro-F1), pilih terbaik, uji pada test.
- Metrik: **Accuracy, Precision, Recall, F1** (macro) + confusion matrix.
- LLM: dijalankan pada **test set yang sama**, dihitung metrik yang sama untuk tiap prompt.

## Hasil

Dataset: Tokopedia Reviews. Evaluasi pada 100 sampel test (stratified), LLM = Gemini `gemini-3.5-flash-lite`.

| Metode | Accuracy | Precision (macro) | Recall (macro) | F1 (macro) |
|--------|----------|------------------|----------------|------------|
| Model Klasik (TF-IDF) | 0.820 | 0.672 | 0.711 | **0.681** |
| LLM zero-shot | 0.830 | 0.561 | 0.645 | 0.577 |
| LLM few-shot | 0.800 | 0.568 | 0.655 | 0.595 |
| LLM role + CoT | **0.840** | 0.570 | 0.649 | 0.586 |

Model klasik unggul pada **macro-F1** (lebih seimbang antar kelas), sedangkan
prompt **CoT** memberi **akurasi** keseluruhan tertinggi. Selisih akurasi antar metode kecil
pada 100 sampel, dan kelas netral paling sulit untuk semua metode LLM. Detail: `evaluation/comparison.csv`,
`comparison_bar.png`, dan confusion matrix per metode.

## Keterbatasan & Rencana Pengembangan

- Domain terbatas pada ulasan produk e-commerce; belum multicabang/aspek.
- Ketergantungan pada koneksi internet & kuota API (LLM).
- Rencana: analisis berbasis aspek, model lokal on-device (TFLite/ONNX), dukungan multi-bahasa.

## Luaran

- Kode sumber & README (repo ini) + tautan dataset.
- Aplikasi Android (APK) hasil `flutter build apk`.
- Slide presentasi (`slides/`).
