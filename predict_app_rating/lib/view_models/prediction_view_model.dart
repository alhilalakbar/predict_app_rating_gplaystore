import 'package:flutter/foundation.dart';

import '../models/app_model.dart';
import '../repositories/prediction_repository.dart';
import '../services/api_service.dart';

enum PredictionStatus { idle, loading, success, error }

/// Mode prediksi yang tersedia.
enum PredictionMode {
  model1,
  model2,
  compare,
}

class PredictionViewModel extends ChangeNotifier {
  PredictionViewModel(this._repository);

  final PredictionRepository _repository;

  // Harus sama dengan nilai df['Category'].unique() pada dataset training.
  // Nilai yang tidak dikenal model akan dianggap kategori pembanding.
  static const categories = [
    'Action',
    'Adventure',
    'Arcade',
    'Art & Design',
    'Auto & Vehicles',
    'Beauty',
    'Board',
    'Books & Reference',
    'Business',
    'Card',
    'Casino',
    'Casual',
    'Comics',
    'Communication',
    'Dating',
    'Education',
    'Educational',
    'Entertainment',
    'Events',
    'Finance',
    'Food & Drink',
    'Health & Fitness',
    'House & Home',
    'Libraries & Demo',
    'Lifestyle',
    'Maps & Navigation',
    'Medical',
    'Music',
    'Music & Audio',
    'News & Magazines',
    'Parenting',
    'Personalization',
    'Photography',
    'Productivity',
    'Puzzle',
    'Racing',
    'Role Playing',
    'Shopping',
    'Simulation',
    'Social',
    'Sports',
    'Strategy',
    'Tools',
    'Travel & Local',
    'Trivia',
    'Video Players & Editors',
    'Weather',
    'Word',
  ];

  static const contentRatings = [
    'Everyone',
    'Teen',
    'Mature 17+',
    'Everyone 10+',
    'Adults only 18+',
    'Unrated',
  ];

  // ---- State form ----
  String category = 'Tools';
  String contentRating = 'Everyone';
  bool free = true;
  bool adSupported = false;
  bool inAppPurchases = false;

  // ---- State mode prediksi ----
  PredictionMode selectedMode = PredictionMode.model2;

  // ---- State hasil prediksi ----
  PredictionStatus status = PredictionStatus.idle;

  // Hasil prediksi masing-masing model.
  PredictionResult? model1Result;
  PredictionResult? model2Result;

  // Hasil perbandingan kedua model.
  PredictionComparison? comparisonResult;

  // Hasil prediksi tunggal untuk kompatibilitas dengan UI lama.
  PredictionResult? result;

  String? errorMessage;

  bool get isLoading => status == PredictionStatus.loading;

  bool get isComparing => selectedMode == PredictionMode.compare;

  // ---- Pengaturan mode prediksi ----
  void setMode(PredictionMode mode) {
    if (selectedMode == mode) return;

    selectedMode = mode;

    // Bersihkan hasil sebelumnya ketika mode berubah.
    _clearResults();

    status = PredictionStatus.idle;
    errorMessage = null;

    notifyListeners();
  }

  // ---- Pengaturan form ----
  void setCategory(String? value) {
    if (value == null) return;

    category = value;
    notifyListeners();
  }

  void setContentRating(String? value) {
    if (value == null) return;

    contentRating = value;
    notifyListeners();
  }

  void setFree(bool value) {
    free = value;
    notifyListeners();
  }

  void setAdSupported(bool value) {
    adSupported = value;
    notifyListeners();
  }

  void setInAppPurchases(bool value) {
    inAppPurchases = value;
    notifyListeners();
  }

  // ---- Membersihkan hasil prediksi ----
  void _clearResults() {
    result = null;
    model1Result = null;
    model2Result = null;
    comparisonResult = null;
  }

  // ---- Proses prediksi ----
  Future<void> predict({
    required int ratingCount,
    required int installs,
    required double price,
    required double size,
  }) async {
    status = PredictionStatus.loading;
    errorMessage = null;

    _clearResults();

    notifyListeners();

    try {
      // Membuat data input untuk API.
      final input = AppInput(
        category: category,
        ratingCount: ratingCount,
        installs: installs,
        price: free ? 0 : price,
        size: size,
        free: free,
        contentRating: contentRating,
        adSupported: adSupported,
        inAppPurchases: inAppPurchases,
      );

      // Menjalankan prediksi sesuai mode yang dipilih.
      switch (selectedMode) {
        case PredictionMode.model1:
          model1Result = await _repository.predictModel1(input);

          // Menyimpan hasil ke variabel utama.
          result = model1Result;
          break;

        case PredictionMode.model2:
          if (ratingCount <= 0) {
            throw const ApiException(
              'Rating Count harus lebih dari 0 '
              'untuk menggunakan Model 2.',
            );
          }

          model2Result = await _repository.predictModel2(input);

          // Menyimpan hasil ke variabel utama.
          result = model2Result;
          break;

        case PredictionMode.compare:
          if (ratingCount <= 0) {
            throw const ApiException(
              'Rating Count harus lebih dari 0 '
              'untuk membandingkan kedua model.',
            );
          }

          comparisonResult = await _repository.compareModels(input);

          // Menyimpan hasil masing-masing model.
          model1Result = comparisonResult!.model1;
          model2Result = comparisonResult!.model2;
          break;
      }

      status = PredictionStatus.success;
    } on ApiException catch (e) {
      errorMessage = e.message;
      status = PredictionStatus.error;
    } catch (e) {
      errorMessage = 'Terjadi kesalahan tak terduga. Coba lagi.';
      status = PredictionStatus.error;

      debugPrint('Prediction Error: $e');
    }

    notifyListeners();
  }

  // ---- Reset seluruh form dan hasil prediksi ----
  void reset() {
    category = 'Tools';
    contentRating = 'Everyone';
    free = true;
    adSupported = false;
    inAppPurchases = false;

    selectedMode = PredictionMode.model2;

    status = PredictionStatus.idle;

    _clearResults();

    errorMessage = null;

    notifyListeners();
  }
}
