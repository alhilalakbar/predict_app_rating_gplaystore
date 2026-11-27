import '../models/app_model.dart';
import '../services/api_service.dart';

class PredictionRepository {
  PredictionRepository(this._api);

  final ApiService _api;

  /// Prediksi menggunakan model dengan Rating Count.
  Future<PredictionResult> predictModel1(AppInput input) async {
    final json = await _api.post(
      '/predict/model-1',
      input.toJson(),
    );

    _validateResponse(json);

    return PredictionResult.fromJson(json);
  }

  /// Prediksi menggunakan model tanpa Rating Count = 0.
  Future<PredictionResult> predictModel2(AppInput input) async {
    final json = await _api.post(
      '/predict/model-2',
      input.toJson(),
    );

    _validateResponse(json);

    return PredictionResult.fromJson(json);
  }

  /// Menjalankan kedua model sekaligus dan membandingkan hasilnya.
  Future<PredictionComparison> compareModels(AppInput input) async {
    final json = await _api.post(
      '/predict/compare',
      input.toJson(),
    );

    _validateResponse(json);

    return PredictionComparison.fromJson(json);
  }

  void _validateResponse(Map<String, dynamic> json) {
    if (json['status'] != 'success') {
      throw ApiException(
        json['message']?.toString() ??
            'Prediksi gagal diproses oleh server.',
      );
    }
  }
}
