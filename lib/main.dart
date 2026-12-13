import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/holiday_store.dart';
import 'data/review_store.dart';
import 'data/sales_store.dart';
import 'ml/sales_forecaster.dart';
import 'ml/sentiment_classifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SentimentClassifier.load();
  await Future.wait(<Future<void>>[
    SalesForecaster.load(),
    SalesStore.instance.load(),
    ReviewStore.instance.load(),
    HolidayStore.instance.load(),
  ]);
  HolidayStore.instance.refresh(); // latar belakang, tidak menahan layar awal
  runApp(const WarungPandaiApp());
}
