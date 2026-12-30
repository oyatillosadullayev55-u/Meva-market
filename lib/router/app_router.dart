import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/product.dart';
import '../l10n/app_localizations.dart';
import '../screens/login_screen.dart';
import '../screens/main_container_screen.dart';
import '../screens/product_detail_screen.dart';

class MarketSession extends ChangeNotifier {
  String _name = '';
  String _phone = '';
  bool _loggedIn = false;
  AppLanguage _language = AppLanguage.uz;
  ThemeMode _theme = ThemeMode.light;

  ThemeMode get themeMode => _theme;

  void login(String name, String phone) {
    _name = name;
    _phone = phone;
    _loggedIn = true;
    notifyListeners();
  }

  void logout() {
    _name = '';
    _phone = '';
    _loggedIn = false;
    notifyListeners();
  }

  void changeLanguage(AppLanguage value) {
    _language = value;
    notifyListeners();
  }

  void changeTheme(ThemeMode value) {
    _theme = value;
    notifyListeners();
  }
}

class AppRouter {
  static GoRouter createRouter(MarketSession session) {
    return GoRouter(
      initialLocation: '/login',
      refreshListenable: session,
      redirect: (context, state) {
        final login = state.uri.path == '/login';
        if (!session._loggedIn && !login) return '/login';
        if (session._loggedIn && login) return '/';
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => LoginScreen(
            language: session._language,
            onLoginSuccess: session.login,
          ),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => ListenableBuilder(
            listenable: session,
            builder: (context, _) => MainContainerScreen(
              userName: session._name,
              userPhone: session._phone,
              language: session._language,
              themeMode: session.themeMode,
              onLanguageChanged: session.changeLanguage,
              onThemeChanged: session.changeTheme,
              onLogout: session.logout,
            ),
          ),
        ),
        GoRoute(
          path: '/product-detail',
          redirect: (context, state) => state.extra is Product ? null : '/',
          builder: (context, state) => ProductDetailScreen(
            product: state.extra as Product,
            language: session._language,
          ),
        ),
      ],
    );
  }
}
