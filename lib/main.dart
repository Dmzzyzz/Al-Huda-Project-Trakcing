import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/server_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ServerSettings.instance.load();
  runApp(const JaminanApp());
}
