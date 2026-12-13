#!/usr/bin/env python3
"""
WarungPandai — Evaluasi Model Analisis Sentimen
===============================================
Membandingkan performa model klasifikasi sentimen (Positif / Netral / Negatif) pada:
  1. Dataset Tokopedia (dengan Balanced Undersampling saat training)
  2. Dataset SmSA / IndoNLU (train_preprocess.tsv -> valid_preprocess.tsv)

Metrik yang dilaporkan:
  - Accuracy
  - Precision, Recall, F1-Score (per kelas, Macro, dan Weighted)
  - Confusion Matrix
"""

import html
import os
import re
import sys

import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)
from sklearn.model_selection import train_test_split
from sklearn.svm import LinearSVC

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

LABELS = ["Negatif", "Netral", "Positif"]
SMSA_MAP = {
    "negative": "Negatif",
    "neutral": "Netral",
    "positive": "Positif",
}


def clean_text(text: str) -> str:
    """Normalisasi teks ulasan bahasa Indonesia."""
    if not isinstance(text, str):
        return ""
    text = html.unescape(text).lower()
    text = re.sub(r"http\S+|www\.\S+", " ", text)
    text = re.sub(r"[^a-z0-9\s]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def map_rating_to_sentiment(rating) -> str | None:
    """Mapping rating bintang 1-5 menjadi 3 kelas sentimen."""
    try:
        r = int(rating)
    except (TypeError, ValueError):
        return None
    if r <= 2:
        return "Negatif"
    if r == 3:
        return "Netral"
    return "Positif"


def evaluate_and_print(title: str, X_train, y_train, X_test, y_test):
    """Latih TF-IDF + LinearSVC & LogisticRegression lalu cetak metrik lengkap."""
    print("\n" + "=" * 68)
    print(f"  {title}")
    print("=" * 68)
    print(f"  Train: {len(X_train):,} | Test: {len(X_test):,}")

    vec = TfidfVectorizer(
        ngram_range=(1, 2),
        max_features=25000,
        min_df=2,
        sublinear_tf=True,
    )
    Xtr = vec.fit_transform(X_train)
    Xte = vec.transform(X_test)

    models = {
        "LinearSVC (Default)": LinearSVC(random_state=42),
        "LinearSVC (Balanced)": LinearSVC(class_weight="balanced", random_state=42),
        "LogisticRegression (Balanced)": LogisticRegression(
            max_iter=1000, class_weight="balanced", random_state=42
        ),
    }

    best_name, best_macro_f1, best_pred = None, -1.0, None

    for name, clf in models.items():
        clf.fit(Xtr, y_train)
        pred = clf.predict(Xte)
        acc = accuracy_score(y_test, pred) * 100
        m_prec = precision_score(y_test, pred, average="macro", zero_division=0) * 100
        m_rec = recall_score(y_test, pred, average="macro", zero_division=0) * 100
        m_f1 = f1_score(y_test, pred, average="macro", zero_division=0) * 100
        w_f1 = f1_score(y_test, pred, average="weighted", zero_division=0) * 100

        print(f"\n  [{name}]")
        print(f"    Accuracy   : {acc:6.2f}%  | Weighted F1 : {w_f1:6.2f}%")
        print(
            f"    Macro Prec : {m_prec:6.2f}%  | Macro Recall: {m_rec:6.2f}%  | Macro F1: {m_f1:6.2f}%"
        )

        if m_f1 > best_macro_f1:
            best_macro_f1 = m_f1
            best_name = name
            best_pred = pred

    print("\n  " + "-" * 64)
    print(f"  DETAIL MODEL TERBAIK (Macro F1): {best_name}")
    print("  " + "-" * 64)
    print(classification_report(y_test, best_pred, labels=LABELS, digits=4, zero_division=0))

    cm = confusion_matrix(y_test, best_pred, labels=LABELS)
    print("  Confusion Matrix (Baris=Aktual, Kolom=Prediksi):")
    print(f"  {'':<10} {'Negatif':>9} {'Netral':>9} {'Positif':>9}")
    for i, lbl in enumerate(LABELS):
        print(f"  {lbl:<10} {cm[i][0]:>9,} {cm[i][1]:>9,} {cm[i][2]:>9,}")


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.abspath(os.path.join(here, "..", ".."))

    # ── 1. Eksperimen Tokopedia dengan Balanced Undersampling saat training
    toko_path = os.path.join(root, "tokopedia-product-reviews-2019.csv")
    if os.path.exists(toko_path):
        df = pd.read_csv(toko_path, usecols=["text", "rating"])
        df["label"] = df["rating"].apply(map_rating_to_sentiment)
        df["clean_text"] = df["text"].apply(clean_text)
        df = df.dropna(subset=["label"])
        df = df[df["clean_text"].str.len() > 0].copy()

        train_df, test_df = train_test_split(
            df, test_size=0.20, random_state=42, stratify=df["label"]
        )
        # Undersample kelas mayoritas pada data latih saja (maks 2.000 per kelas)
        min_cnt = train_df["label"].value_counts().min()
        balanced_train = pd.concat(
            [
                g.sample(n=min(len(g), min_cnt * 2), random_state=42)
                for _, g in train_df.groupby("label")
            ]
        ).sample(frac=1.0, random_state=42)
        evaluate_and_print(
            "1. TOKOPEDIA (Train Balanced Undersampling -> Uji Test Set Asli)",
            balanced_train["clean_text"],
            balanced_train["label"],
            test_df["clean_text"],
            test_df["label"],
        )

    # ── 2. Eksperimen Dataset SmSA (IndoNLU)
    smsa_train_path = os.path.join(root, "data", "raw", "smsa", "train_preprocess.tsv")
    smsa_valid_path = os.path.join(root, "data", "raw", "smsa", "valid_preprocess.tsv")
    if os.path.exists(smsa_train_path) and os.path.exists(smsa_valid_path):
        tr_smsa = pd.read_csv(
            smsa_train_path, sep="\t", header=None, names=["text", "raw_label"]
        )
        va_smsa = pd.read_csv(
            smsa_valid_path, sep="\t", header=None, names=["text", "raw_label"]
        )
        for d in (tr_smsa, va_smsa):
            d["label"] = d["raw_label"].map(SMSA_MAP)
            d["clean_text"] = d["text"].apply(clean_text)

        tr_smsa = tr_smsa.dropna(subset=["label"])
        va_smsa = va_smsa.dropna(subset=["label"])

        print("\n" + "=" * 68)
        print("  DISTRIBUSI DATASET SmSA (Train 11.000 | Valid 1.260)")
        print("=" * 68)
        for lbl in LABELS:
            cnt = (tr_smsa["label"] == lbl).sum()
            print(f"    - {lbl:<8} : {cnt:>6,} ({cnt / len(tr_smsa) * 100:5.2f}%)")

        evaluate_and_print(
            "2. DATASET SmSA (IndoNLU: Train -> Validasi)",
            tr_smsa["clean_text"],
            tr_smsa["label"],
            va_smsa["clean_text"],
            va_smsa["label"],
        )


if __name__ == "__main__":
    main()
