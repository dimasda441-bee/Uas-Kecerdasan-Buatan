# Outline Slide Presentasi (10 menit)

> Struktur singkat untuk presentasi UAS. Bisa dikonversi ke PowerPoint nanti.

## Slide 1 — Judul
- Analisis Sentimen Ulasan Bahasa Indonesia: Klasik vs LLM (3 Strategi Prompt)
- Nama + NIM + kelas + mata kuliah

## Slide 2 — Latar Belakang & Masalah
- Ribuan ulasan pelanggan sulit dipantau manual
- Butuh klasifikasi sentimen otomatis + memilih metode terbaik

## Slide 3 — Tujuan & Inovasi
- Bandingkan model klasik (TF-IDF) vs LLM secara adil (test set sama)
- 3 variasi prompt: zero-shot, few-shot, role+CoT
- Aplikasi Android menampilkan label + alasan (reasoning)

## Slide 4 — Dataset
- Sumber: Kaggle "Tokopedia Reviews" (±70k ulasan, Bahasa Indonesia)
- Label Positif/Netral/Negatif dari rating; kelas tidak seimbang

## Slide 5 — Preprocessing
- Cleaning, case folding, normalisasi slang, tokenisasi
- Stopword & stemming (Sastrawi)

## Slide 6 — Model Klasik
- TF-IDF (1–2 gram) + LogisticRegression / LinearSVC / MultinomialNB
- Pilih terbaik via macro-F1 validasi

## Slide 7 — Integrasi LLM
- Gemini API (gemini-3.5-flash-lite), temperature 0
- 3 prompt dibandingkan; parsing label & alasan

## Slide 8 — Arsitektur Sistem
- Android (Flutter) → REST API (Flask) → model klasik + Gemini
- Diagram alur request/response

## Slide 9 — Hasil Evaluasi
- Tabel perbandingan Accuracy/Precision/Recall/F1 (model klasik vs 3 prompt)
- Confusion matrix + grafik perbandingan

## Slide 10 — Demo
- Screenshot aplikasi: input teks, pilih metode, hasil prediksi
- Uji teks baru (di luar dataset)

## Slide 11 — Keterbatasan & Rencana
- Domain e-commerce, butuh internet/kuota
- Rencana: analisis aspek, model lokal on-device

## Slide 12 — Penutup
- Repo GitHub + APK + tautan dataset
- Terima kasih
