import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'israel_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    PddAppShell(
      config: israelConfig,
      bankLoader: () async => reviewedIsraelBank(
        await QuestionBank.loadFromAsset(israelConfig.bankAssetPath),
      ),
      read: prefs.getString,
      write: prefs.setString,
    ),
  );
}
