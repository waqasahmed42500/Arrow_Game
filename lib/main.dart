import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'game/painter/vehicle_sprites.dart';
import 'services/ads/ad_service.dart';
import 'services/purchases/purchase_service.dart';
import 'services/audio/audio_service.dart';
import 'services/progress/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AudioService.instance.init();
  await VehicleSprites.load();
  final progress = await ProgressService.open();
  unawaited(PurchaseService.instance.start(progress));
  runApp(ArrowRealmsApp(progress: progress));
  unawaited(AdService.instance.init());
}