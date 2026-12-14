import 'package:flutter/material.dart';

import 'screens/legal_screen.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    KafeApp(
      state: AppState(
        backend: FakeBackend(),
        payments: FakePayments(),
      ),
    ),
  );
}

class KafeApp extends StatelessWidget {
  const KafeApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ValueListenableBuilder(
        valueListenable: state.brand,
        builder: (context, activeBrand, _) => ValueListenableBuilder(
          valueListenable: state.themeMode,
          builder: (context, mode, home) => MaterialApp(
            title: activeBrand.name,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light, activeBrand),
            darkTheme: buildTheme(Brightness.dark, activeBrand),
            themeMode: mode,
            home: home,
            routes: LegalPage.routes,
          ),
          child: const AppShell(),
        ),
      ),
    );
  }
}
