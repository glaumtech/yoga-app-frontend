// Opens only the guide, with a demo admin. Lets the guide be tried on a phone:
//   flutter run -t tool/google_drive_guide/guide_preview.dart
import 'package:flutter/material.dart';
import 'package:yoga_champ/core/constants/app_constants.dart';
import 'package:yoga_champ/core/theme/app_theme.dart';
import 'package:yoga_champ/core/utils/storage_service.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/google_drive_guide_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  await StorageService.setString(AppConstants.userKey, '{"id":"preview","userTypeName":"ORG_ADMIN"}');
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: const GoogleDriveGuideScreen(),
  ));
}
