import time
from concurrent.futures import ThreadPoolExecutor
import requests

URL = "http://127.0.0.1:8000/predict"

BODY = {
    "Category": "Tools",
    "Rating Count": 2500,
    "Installs": 100000,
    "Price": 0,
    "Size": 25.5,
    "Free": True,
    "Content Rating": "Everyone",
    "Ad Supported": False,
    "In App Purchases": False,
}

session = requests.Session()


def kirim_request(_):
    waktu_awal = time.perf_counter()
    try:
        r = session.post(URL, json=BODY, timeout=15)
        data = r.json()
        if r.status_code == 200 and data.get("status") == "success":
            berhasil = True
        else:
            berhasil = False
    except Exception:
        berhasil = False

    waktu_akhir = time.perf_counter()
    durasi = waktu_akhir - waktu_awal
    return durasi, berhasil


def jalankan_uji(n, workers):
    waktu_mulai = time.perf_counter()

    with ThreadPoolExecutor(max_workers=workers) as ex:
        hasil = list(ex.map(kirim_request, range(n)))

    waktu_selesai = time.perf_counter()
    total_waktu = waktu_selesai - waktu_mulai

    # Pisahkan waktu latensi dan hitung jumlah gagal memakai loop dasar
    daftar_latensi = []
    jumlah_gagal = 0

    for item in hasil:
        durasi = item[0]
        berhasil = item[1]
        daftar_latensi.append(durasi)
        if not berhasil:
            jumlah_gagal = jumlah_gagal + 1

    # Urutkan data latensi dari kecil ke besar
    daftar_latensi.sort()
    banyak_data = len(daftar_latensi)

    # Ambil nilai pada posisi persentil
    idx_50 = int(0.50 * banyak_data)
    if idx_50 >= banyak_data:
        idx_50 = banyak_data - 1

    idx_95 = int(0.95 * banyak_data)
    if idx_95 >= banyak_data:
        idx_95 = banyak_data - 1

    idx_99 = int(0.99 * banyak_data)
    if idx_99 >= banyak_data:
        idx_99 = banyak_data - 1

    p50 = daftar_latensi[idx_50]
    p95 = daftar_latensi[idx_95]
    p99 = daftar_latensi[idx_99]

    rps = n / total_waktu
    persen_error = (jumlah_gagal / n) * 100

    print(
        f"n={n} w={workers} | "
        f"p50={p50:.3f}s p95={p95:.3f}s p99={p99:.3f}s | "
        f"rps={rps:.1f} error={persen_error:.1f}%"
    )


jalankan_uji(50, 1)   # 50 request berurutan
jalankan_uji(10, 10)  # 10 request bersamaan
session.close()