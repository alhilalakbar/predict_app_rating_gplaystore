
from pathlib import Path

import joblib
import pandas as pd

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field


# ==========================================
# 1. INISIALISASI APLIKASI FASTAPI
# ==========================================
app = FastAPI(
    title="API Prediksi Rating Google Play Store",
    description=(
        "Backend prediksi rating Google Play Store "
        "menggunakan dua model Random Forest."
    ),
    version="2.0",
)


# ==========================================
# 2. PENGATURAN CORS
# ==========================================
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ==========================================
# 3. MEMUAT MODEL DAN KOLOM FITUR
# ==========================================
BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "models"

print("Memuat model dan kolom fitur...")

# Model 1: Dilatih dengan data Rating Count = 0
model_dengan_rc = joblib.load(
    MODEL_DIR / "model_regresi_rating_dengan_rc.pkl"
)
kolom_dengan_rc = joblib.load(
    MODEL_DIR / "kolom_fitur_regresi_dengan_rc.pkl"
)

# Model 2: Dilatih tanpa data Rating Count = 0
model_tanpa_rc = joblib.load(
    MODEL_DIR / "model_regresi_rating_tanpa_rc.pkl"
)
kolom_tanpa_rc = joblib.load(
    MODEL_DIR / "kolom_fitur_regresi_tanpa_rc.pkl"
)

print("Kedua model berhasil dimuat.")


# ==========================================
# 4. STRUKTUR DATA INPUT
# ==========================================
class AppInput(BaseModel):
    Category: str

    # Model dengan RC menerima nilai 0.
    # Validasi model tanpa RC dilakukan di endpoint.
    Rating_Count: int = Field(
        ...,
        alias="Rating Count",
        ge=0,
    )

    Installs: int = Field(..., ge=0)
    Price: float = Field(..., ge=0)
    Size: float = Field(..., gt=0)

    Free: bool

    Content_Rating: str = Field(
        ...,
        alias="Content Rating",
    )

    Ad_Supported: bool = Field(
        ...,
        alias="Ad Supported",
    )

    In_App_Purchases: bool = Field(
        ...,
        alias="In App Purchases",
    )


# ==========================================
# 5. FUNGSI PREPROCESSING DATA
# ==========================================
def preprocess_input(data: AppInput, model_columns):
    """
    Mengubah input JSON menjadi DataFrame
    dengan struktur kolom yang sesuai model.
    """

    input_dict = data.model_dump(by_alias=True)

    df_input = pd.DataFrame([input_dict])

    # One-Hot Encoding
    df_input = pd.get_dummies(df_input)

    # Menyamakan kolom dengan data training
    df_input = df_input.reindex(
        columns=model_columns,
        fill_value=0,
    )

    return df_input


# ==========================================
# 6. FUNGSI PREDIKSI
# ==========================================
def run_prediction(data: AppInput, model, model_columns):
    """
    Melakukan prediksi menggunakan model yang dipilih.
    """

    df_input = preprocess_input(data, model_columns)

    prediction = model.predict(df_input)

    hasil = float(prediction[0])

    # Membatasi hasil pada skala rating 0 sampai 5
    hasil = max(0.0, min(5.0, hasil))

    return round(hasil, 2)


# ==========================================
# 7. ENDPOINT UTAMA
# ==========================================
@app.get("/")
def home():
    return {
        "status": "success",
        "message": "API Prediksi Rating aktif!",
        "version": "2.0",
        "models": [
            "Random Forest dengan Rating Count",
            "Random Forest tanpa Rating Count = 0",
        ],
        "documentation": "/docs",
    }


# ==========================================
# 8. PREDIKSI MODEL 1 (DENGAN RC)
# ==========================================
@app.post("/predict/model-1")
def predict_model_1(data: AppInput):
    try:
        hasil = run_prediction(
            data,
            model_dengan_rc,
            kolom_dengan_rc,
        )

        return {
            "status": "success",
            "model": "dengan_rating_count",
            "predicted_rating": hasil,
        }

    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=str(e),
        )


# ==========================================
# 9. PREDIKSI MODEL 2 (TANPA RC = 0)
# ==========================================
@app.post("/predict/model-2")
def predict_model_2(data: AppInput):
    # Model kedua tidak dilatih dengan data RC = 0.
    if data.Rating_Count <= 0:
        raise HTTPException(
            status_code=422,
            detail=(
                "Rating Count harus lebih dari 0 "
                "untuk menggunakan model tanpa RC = 0."
            ),
        )

    try:
        hasil = run_prediction(
            data,
            model_tanpa_rc,
            kolom_tanpa_rc,
        )

        return {
            "status": "success",
            "model": "tanpa_rating_count_nol",
            "predicted_rating": hasil,
        }

    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=str(e),
        )


# ==========================================
# 10. MEMBANDINGKAN KEDUA MODEL
# ==========================================
@app.post("/predict/compare")
def compare_models(data: AppInput):
    # Kedua model hanya bisa dibandingkan secara langsung
    # apabila Rating Count lebih dari 0.
    if data.Rating_Count <= 0:
        raise HTTPException(
            status_code=422,
            detail=(
                "Perbandingan kedua model membutuhkan "
                "Rating Count lebih dari 0."
            ),
        )

    try:
        hasil_model_1 = run_prediction(
            data,
            model_dengan_rc,
            kolom_dengan_rc,
        )

        hasil_model_2 = run_prediction(
            data,
            model_tanpa_rc,
            kolom_tanpa_rc,
        )

        selisih = round(
            abs(hasil_model_1 - hasil_model_2),
            2,
        )

        return {
            "status": "success",
            "comparison": {
                "model_1": {
                    "name": "Dengan Rating Count",
                    "predicted_rating": hasil_model_1,
                },
                "model_2": {
                    "name": "Tanpa Rating Count = 0",
                    "predicted_rating": hasil_model_2,
                },
                "difference": selisih,
            },
        }

    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=str(e),
        )


# ==========================================
# 11. ENDPOINT LAMA (KOMPATIBILITAS)
# ==========================================
@app.post("/predict")
def predict_rating(data: AppInput):
    """
    Endpoint lama tetap diarahkan ke Model 2.
    """

    return predict_model_2(data)
