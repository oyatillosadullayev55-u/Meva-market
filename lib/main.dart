import 'package:flutter/material.dart';
import 'router/app_router.dart';

void main() {
  runApp(const MevaMarketApp());
}

class MevaMarketApp extends StatefulWidget {
  const MevaMarketApp({super.key});

  @override
  State<MevaMarketApp> createState() => _MevaMarketAppState();
}

class _MevaMarketAppState extends State<MevaMarketApp> {
  final _session = MarketSession();
  late final _router = AppRouter.createRouter(_session);

  @override
  void dispose() {
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) => MaterialApp.router(
        title: 'Meva Market',
        debugShowCheckedModeBanner: false,
        themeMode: _session.themeMode,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E7D32),
            secondary: const Color(0xFFFF8F00),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E7D32),
            secondary: const Color(0xFFFF8F00),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        routerConfig: _router,
      ),
    );
  }
}
