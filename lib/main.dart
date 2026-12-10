import 'package:flutter/material.dart';
import 'app.dart';
import 'features/notifications/data/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushService.init();
  runApp(const EscolaEmDiaApp());
}
