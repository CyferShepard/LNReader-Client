import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/config.dart';
import 'package:light_novel_reader_client/pages/auth/login.dart';
import 'package:light_novel_reader_client/pages/auth/register.dart';
import 'package:light_novel_reader_client/pages/server_error.dart';
import 'package:light_novel_reader_client/pages/settings/admin/server_page.dart';
import 'package:light_novel_reader_client/services/offline_store.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/shell/app_shell.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

updateChecker() {
  try {
    client.getVersion().then(
      (configs) {
        Config? config = configs.firstWhereOrNull((c) => c.type == platformType);
        if (config != null && config.version.isNotEmpty && config.version != latestVersion) {
          latestVersion = config.version;
          uiController.hasUpdates = compareVersions(appVersion, config.version) < 0;
          latestVersionUrl = config.url;
        }
      },
    );
  } catch (e) {
    print('Error fetching server version: $e');
    uiController.hasUpdates = false;
  }
}

void startUpdateCheckerLoop() {
  updateChecker();
  Timer.periodic(const Duration(minutes: 5), (timer) => updateChecker());
}

Future<void> main() async {
  try {
    FlutterError.onError = (FlutterErrorDetails details) {
      logger.error('Flutter Error: ${details.exceptionAsString()}');
      FlutterError.dumpErrorToConsole(details);
    };
    runZoned(
      () async {
        WidgetsFlutterBinding.ensureInitialized();
        await serverController.loadServerUrl();
        await authController.loadAuth();
        await uiController.loadUISettings();
        await OfflineStore.instance.init();
        // Wait briefly for the theme fonts so the first layout isn't measured with a fallback font.
        try {
          await GoogleFonts.pendingFonts([GoogleFonts.inter(), GoogleFonts.literata()]).timeout(const Duration(seconds: 3));
        } catch (_) {}

        try {
          startUpdateCheckerLoop();
        } catch (e) {
          print('Error fetching app version: $e');
        }

        runApp(const MyApp());
      },
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          logger.log(line);
          parent.print(zone, line);
        },
        errorCallback: (self, parent, zone, error, stackTrace) {
          logger.error(error.toString());
          parent.errorCallback(zone, error, stackTrace);
          return null;
        },
      ),
    );
  } catch (e, st) {
    print('Error in main(): $e\n$st');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (authController.auth.isAuthenticated && !uiController.initialDataLoaded) {
        apiController.fetchSources();
        historyController.getHistory();
        favouritesController.getFavourites(getCategories: true);
        updatesController.getUpdates();
        uiController.markInitialDataLoaded();
      }
      final accent = uiController.accentIndex;
      return MaterialApp(
        title: 'Light Novel Reader',
        theme: AppTheme.getLightTheme(accentIndex: accent),
        darkTheme: AppTheme.getDarkTheme(accentIndex: accent),
        themeMode: themeMode.value,
        debugShowCheckedModeBanner: false,
        home: const HomePage(),
      );
    });
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (serverController.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (!serverController.serverResponse.success && serverController.serverResponse.message.isNotEmpty) {
        return const Scaffold(body: ServerErrorView());
      }
      if (!authController.auth.isAuthenticated) {
        return const AuthScreen();
      }
      return const AppShell();
    });
  }
}

/// Signed-out entry: sign in, register (when the server allows it) and
/// server settings, without the old drawer navigator.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final serverOk = serverController.serverResponse.success;
      final tabs = <(String, IconData, Widget)>[
        if (serverOk) ('Sign in', Icons.login_rounded, const LoginPage()),
        if (serverOk && serverController.canRegister) ('Register', Icons.person_add_alt_rounded, const RegisterPage()),
        ('Server', Icons.dns_outlined, const SingleChildScrollView(child: ServerPage())),
      ];
      final index = _tab.clamp(0, tabs.length - 1);
      final c = context.colors;
      return Scaffold(
        body: SafeArea(
          child: Column(children: [
            const UpdateBanner(),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.menu_book_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Text('LNReader', style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 20),
            if (tabs.length > 1)
              SegmentedButton<int>(
                segments: [
                  for (int i = 0; i < tabs.length; i++) ButtonSegment(value: i, icon: Icon(tabs[i].$2), label: Text(tabs[i].$1)),
                ],
                showSelectedIcon: false,
                selected: {index},
                onSelectionChanged: (s) {
                  authController.clearFields();
                  uiController.settingsPage = 'main';
                  setState(() => _tab = s.first);
                },
              ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: tabs[index].$3,
                ),
              ),
            ),
          ]),
        ),
      );
    });
  }
}
