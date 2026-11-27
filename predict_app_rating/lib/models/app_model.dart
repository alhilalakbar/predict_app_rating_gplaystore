/// Data input yang dikirim ke FastAPI.
/// Nama key harus sesuai dengan alias Pydantic di backend.
class AppInput {
  final String category;
  final int ratingCount;
  final int installs;
  final double price;
  final double size;
  final bool free;
  final String contentRating;
  final bool adSupported;
  final bool inAppPurchases;

  const AppInput({
    required this.category,
    required this.ratingCount,
    required this.installs,
    required this.price,
    required this.size,
    required this.free,
    required this.contentRating,
    required this.adSupported,
    required this.inAppPurchases,
  });

  Map<String, dynamic> toJson() => {
        'Category': category,
        'Rating Count': ratingCount,
        'Installs': installs,
        'Price': price,
        'Size': size,
        'Free': free,
        'Content Rating': contentRating,
        'Ad Supported': adSupported,
        'In App Purchases': inAppPurchases,
      };
}

/// Hasil prediksi dari satu model.
class PredictionResult {
  final double rating;
  final String model;

  const PredictionResult({
    required this.rating,
    required this.model,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final ratingValue = json['predicted_rating'];

    if (ratingValue is! num) {
      throw const FormatException(
        'Respons API tidak memuat predicted_rating yang valid.',
      );
    }

    return PredictionResult(
      rating: ratingValue.toDouble(),
      model: json['model']?.toString() ?? 'unknown',
    );
  }

  String get label {
    if (rating >= 4.5) return 'Sangat Baik';
    if (rating >= 4.0) return 'Baik';
    if (rating >= 3.5) return 'Cukup';
    return 'Perlu Ditingkatkan';
  }
}

/// Hasil perbandingan dua model Random Forest.
class PredictionComparison {
  final PredictionResult model1;
  final PredictionResult model2;
  final double difference;

  const PredictionComparison({
    required this.model1,
    required this.model2,
    required this.difference,
  });

  factory PredictionComparison.fromJson(Map<String, dynamic> json) {
    final comparison = json['comparison'];

    if (comparison is! Map<String, dynamic>) {
      throw const FormatException(
        'Respons API tidak memuat data comparison yang valid.',
      );
    }

    final model1Json = comparison['model_1'];
    final model2Json = comparison['model_2'];
    final differenceJson = comparison['difference'];

    if (model1Json is! Map<String, dynamic> ||
        model2Json is! Map<String, dynamic> ||
        differenceJson is! num) {
      throw const FormatException(
        'Struktur hasil perbandingan model tidak valid.',
      );
    }

    return PredictionComparison(
      model1: PredictionResult(
        rating: _readRating(model1Json),
        model: model1Json['name']?.toString() ?? 'Model 1',
      ),
      model2: PredictionResult(
        rating: _readRating(model2Json),
        model: model2Json['name']?.toString() ?? 'Model 2',
      ),
      difference: differenceJson.toDouble(),
    );
  }

  static double _readRating(Map<String, dynamic> json) {
    final value = json['predicted_rating'];

    if (value is! num) {
      throw const FormatException(
        'Nilai prediksi model tidak valid.',
      );
    }

    return value.toDouble();
  }
}
