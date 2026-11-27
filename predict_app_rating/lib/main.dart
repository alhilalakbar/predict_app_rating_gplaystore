import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'repositories/prediction_repository.dart';
import 'services/api_service.dart';
import 'view_models/prediction_view_model.dart';
import 'views/prediction_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PredictionViewModel(
        PredictionRepository(ApiService()),
      ),
      child: MaterialApp(
        title: 'Prediksi Rating Play Store',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        ),
        home: const PredictionView(),
      ),
    );
  }
}
