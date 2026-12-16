import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controllers/app_controller.dart';
import 'theme/app_colors.dart';
import 'views/category_page.dart';
import 'views/detail_page.dart';
import 'views/home_page.dart';
import 'views/profile_page.dart';
import 'views/saved_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Mengatur tampilan status bar transparan untuk antarmuka modern
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const LokaNusantaraApp());
}

/// Root widget yang mengatur state owner, tema global, dan peta routing aplikasi.
class LokaNusantaraApp extends StatefulWidget {
  final AppController? controller;

  const LokaNusantaraApp({super.key, this.controller});

  @override
  State<LokaNusantaraApp> createState() => _LokaNusantaraAppState();
}

class _LokaNusantaraAppState extends State<LokaNusantaraApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppControllerScope(
      controller: _controller,
      child: MaterialApp(
        title: 'LokaNusantara - Wisata & Kuliner Lokal',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          primaryColor: AppColors.primaryTeal,
          scaffoldBackgroundColor: AppColors.backgroundLight,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primaryTeal,
            primary: AppColors.primaryTeal,
            secondary: AppColors.accentAmber,
            surface: AppColors.surfaceWhite,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.surfaceWhite,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
          ),
        ),
        initialRoute: HomePage.routeName,
        routes: {
          HomePage.routeName: (context) => const HomePage(),
          CategoryPage.routeName: (context) =>
              const CategoryPage(isStandalone: true),
          DetailPage.routeName: (context) => const DetailPage(),
          SavedPage.routeName: (context) => const SavedPage(isStandalone: true),
          ProfilePage.routeName: (context) =>
              const ProfilePage(isStandalone: true),
        },
      ),
    );
  }
}
