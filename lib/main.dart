import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

// IMPORT PAGES
import 'pages/home_page.dart';
import 'pages/scan_page.dart';
import 'pages/stats_page.dart';
import 'pages/tips_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 FIX ERROR LOCALE
  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _ScanPayAppState();
}

class _ScanPayAppState extends State<MyApp> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    HomePage(),
    ScanPage(),
    StatsPage(),
    TipsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ScanPay',

      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
      ),

      home: Scaffold(
        body: pages[currentIndex],

        // 🔥 BOTTOM NAVIGATION
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,
          selectedItemColor: Colors.green,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,

          onTap: (index) {
            setState(() {
              currentIndex = index;
            });
          },

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.camera_alt),
              label: 'Scan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'Stats',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.lightbulb),
              label: 'Tips',
            ),
          ],
        ),
      ),
    );
  }
}