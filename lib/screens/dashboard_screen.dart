import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_provider.dart';
import 'ping_screen.dart';
import 'lan_scanner_screen.dart';
import 'dns_lookup_screen.dart';
import 'ip_info_screen.dart';
import 'history_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const PingScreen(),
    const LanScannerScreen(),
    const DnsLookupScreen(),
    const IPInfoScreen(),
    const HistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey[300]!.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.shifting,
          selectedItemColor: Theme.of(context).primaryColor,
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: false,
          elevation: 0,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.network_check_outlined),
              activeIcon: const Icon(Icons.network_check),
              label: langProvider.t('tab_ping'),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.devices_other_outlined),
              activeIcon: const Icon(Icons.devices_other),
              label: langProvider.t('tab_lan'),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.dns_outlined),
              activeIcon: const Icon(Icons.dns),
              label: langProvider.t('tab_dns'),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.public_outlined),
              activeIcon: const Icon(Icons.public),
              label: langProvider.t('tab_ip'),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.history_outlined),
              activeIcon: const Icon(Icons.history),
              label: langProvider.t('tab_history'),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            ),
          ],
        ),
      ),
    );
  }
}
