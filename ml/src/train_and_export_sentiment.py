#!/usr/bin/env python3
"""
WarungPandai — Training & Ekspor Model Sentimen (SmSA) ke TFLite + JSON
=======================================================================
Melatih model TF-IDF + Logistic Regression pada dataset SmSA (IndoNLU),
mengonversinya ke TensorFlow Lite (.tflite) beserta file pendamping (.json),
lalu menyalinnya ke assets/models/ untuk dipakai aplikasi Flutter.
"""

import html
import json
import os
import re
import shutil
import sys

import numpy as np
import pandas as pd
import tensorflow as tf
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

LABELS = ["Negatif", "Netral", "Positif"]
SMSA_MAP = {
    "negative": "Negatif",
    "neutral": "Netral",
    "positive": "Positif",
}


def clean_text(text: str) -> str:
    """Normalisasi teks — harus identik dengan implementasi di Dart."""
    if not isinstance(text, str):
        return ""
    text = html.unescape(text).lower()
    text = re.sub(r"http\S+|www\.\S+", " ", text)
    text = re.sub(r"[^a-z0-9\s]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.abspath(os.path.join(here, "..", ".."))
    train_path = os.path.join(root, "data", "raw", "smsa", "train_preprocess.tsv")
    valid_path = os.path.join(root, "data", "raw", "smsa", "valid_preprocess.tsv")

    if not os.path.exists(train_path) or not os.path.exists(valid_path):
        print("Dataset SmSA belum ditemukan di data/raw/smsa/")
        sys.exit(1)

    tr = pd.read_csv(train_path, sep="\t", header=None, names=["text", "raw_label"])
    va = pd.read_csv(valid_path, sep="\t", header=None, names=["text", "raw_label"])

    for d in (tr, va):
        d["label"] = d["raw_label"].map(SMSA_MAP)
        d["clean_text"] = d["text"].apply(clean_text)

    tr = tr.dropna(subset=["label"])
    va = va.dropna(subset=["label"])

    vectorizer = TfidfVectorizer(
        ngram_range=(1, 2),
        max_features=8000,
        min_df=2,
        sublinear_tf=True,
    )
    X_train = vectorizer.fit_transform(tr["clean_text"])
    X_valid = vectorizer.transform(va["clean_text"])

    clf = LogisticRegression(
        max_iter=1000,
        C=2.0,
        class_weight="balanced",
        random_state=42,
    )
    clf.fit(X_train, tr["label"])

    pred = clf.predict(X_valid)
    acc = accuracy_score(va["label"], pred) * 100
    print(f"Validasi SmSA Accuracy: {acc:.2f}%")
    print(classification_report(va["label"], pred, labels=LABELS, digits=4))

    # Susun model Keras identik dengan bobot LogisticRegression agar dapat diekspor ke TFLite
    vocab_size = len(vectorizer.vocabulary_)
    classes = list(clf.classes_)  # urut alfabet: ['Negatif', 'Netral', 'Positif']
    weights = clf.coef_.T.astype(np.float32)  # shape: (vocab_size, 3)
    bias = clf.intercept_.astype(np.float32)  # shape: (3,)

    keras_model = tf.keras.Sequential([
        tf.keras.layers.Input(shape=(vocab_size,), dtype=tf.float32, name="tfidf_input"),
        tf.keras.layers.Dense(len(classes), activation="softmax", name="sentiment_output"),
    ])
    keras_model.layers[0].set_weights([weights, bias])

    # Verifikasi kesamaan prediksi scikit-learn vs Keras
    sample_x = X_valid[:20].toarray().astype(np.float32)
    sk_probs = clf.predict_proba(X_valid[:20])
    tf_probs = keras_model.predict(sample_x, verbose=0)
    assert np.allclose(sk_probs, tf_probs, atol=1e-4), "Prediksi Keras != sklearn!"

    # Ekspor ke TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(keras_model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    tflite_model = converter.convert()

    exported_dir = os.path.join(root, "ml", "exported")
    assets_dir = os.path.join(root, "assets", "models")
    os.makedirs(exported_dir, exist_ok=True)
    os.makedirs(assets_dir, exist_ok=True)

    tflite_path = os.path.join(exported_dir, "sentiment_model.tflite")
    json_path = os.path.join(exported_dir, "sentiment_model.json")

    with open(tflite_path, "wb") as f:
        f.write(tflite_model)

    # Ekspor kosakata, IDF, dan bobot untuk inferensi langsung lintas platform (termasuk Web)
    idf_arr = vectorizer.idf_
    vocab_data = {}
    for term, idx in vectorizer.vocabulary_.items():
        vocab_data[term] = [int(idx), round(float(idf_arr[idx]), 6)]

    metadata = {
        "model": "tfidf_logreg_smsa",
        "classes": classes,
        "vocab_size": vocab_size,
        "ngram_range": [1, 2],
        "sublinear_tf": True,
        "vocab": vocab_data,
        "weights": np.round(weights, 6).tolist(),
        "bias": np.round(bias, 6).tolist(),
    }
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(metadata, f, ensure_ascii=False)

    shutil.copy2(tflite_path, os.path.join(assets_dir, "sentiment_model.tflite"))
    shutil.copy2(json_path, os.path.join(assets_dir, "sentiment_model.json"))

    print(f"TFLite tersimpan : {tflite_path} ({os.path.getsize(tflite_path) / 1024:.1f} KB)")
    print(f"JSON tersimpan   : {json_path} ({os.path.getsize(json_path) / 1024:.1f} KB)")
    print(f"Disalin ke       : {assets_dir}")


if __name__ == "__main__":
    main()
