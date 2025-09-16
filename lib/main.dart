import 'package:expense_tracker/DBHelper/DatabaseHelper.dart';
import 'package:expense_tracker/Home/HomeScreen.dart';
import 'package:expense_tracker/login.dart';
import 'package:expense_tracker/provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:page_transition/page_transition.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animated_splash_screen/animated_splash_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await DatabaseHelper.initializeDatabase();
  // await DatabaseHelper.initializeDatabase();
  final themeProvider = ThemeProvider();

  await themeProvider.loadTheme();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),
        ChangeNotifierProvider(create: (_) => themeProvider),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Future<Map<String, String>?> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username');
    final password = prefs.getString('password');

    if (username != null && password != null) {
      return {'username': username, 'password': password};
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'Expense Tracker',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            primaryColor: themeProvider.primaryColor,
            scaffoldBackgroundColor: themeProvider.backgroundColor,
            appBarTheme: AppBarTheme(
              backgroundColor: themeProvider.accentColor,
              foregroundColor: (themeProvider.currentTheme.name == 'Forest' ||
                  themeProvider.currentTheme.name == 'Berry' ||
                  themeProvider.currentTheme.name == 'Classic')
                  ? const Color(0xFFF9F9F9)
                  : Colors.black,
              elevation: 10,
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: themeProvider.accentColor,
                foregroundColor: Colors.black,
              ),
            ),
            floatingActionButtonTheme: FloatingActionButtonThemeData(
              backgroundColor: themeProvider.accentColor,
              foregroundColor: Colors.black,
            ),
            chipTheme: ChipThemeData(
              backgroundColor: themeProvider.accentColor.withOpacity(0.5),
              selectedColor: themeProvider.accentColor,
              labelStyle: const TextStyle(color: Colors.black),
            ),
            cardTheme: CardTheme(
              color: themeProvider.backgroundColor,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            colorScheme:
            ColorScheme.fromSeed(seedColor: themeProvider.accentColor),
            useMaterial3: true,
          ),
          home: FutureBuilder<Widget>(
            future: _checkLoginStatus().then((credentials) {
              if (credentials != null) {
                return HomeScreen(
                  username: credentials['username']!,
                  password: credentials['password']!,
                );
              } else {
                return const LoginScreen();
              }
            }),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              return AnimatedSplashScreen(
                splash: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/diamond.png',
                          width: 150,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                nextScreen: snapshot.data!,
                splashTransition: SplashTransition.fadeTransition,
                pageTransitionType: PageTransitionType.fade,
                backgroundColor: Colors.white,
                duration: 2000,
              );
            },
          ),
        );
      },
    );
  }
}

class ThemeOption {
  final String name;
  final Color backgroundColor;
  final Color accentColor;
  final Color primaryColor;

  ThemeOption({
    required this.name,
    required this.backgroundColor,
    required this.accentColor,
    required this.primaryColor,
  });
}

extension GroupBy<T> on Iterable<T> {
  Map<K, List<T>> groupBy<K>(K Function(T) keyFn) {
    final map = <K, List<T>>{};
    for (var element in this) {
      final key = keyFn(element);
      map.putIfAbsent(key, () => []).add(element);
    }
    return map;
  }
}

class StatisticItem extends StatelessWidget {
  final String title;
  final String value;

  const StatisticItem({
    Key? key,
    required this.title,
    required this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(color: Theme.of(context).primaryColor)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}