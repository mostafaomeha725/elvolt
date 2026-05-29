import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../models/models.dart';
import '../students/students_screen.dart';
import '../attendance/attendance_screen.dart';
import '../payments/payments_screen.dart';
import '../settings/settings_screen.dart';
import 'dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _refreshKey = 0; // للتحكم في عمل ريفرش عند الضغط
  AppUser? _currentUser;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final user = await AuthService().currentUserData;

      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _loading = false;
      });

      if (user == null) {
        await AuthService().signOut();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
      await AuthService().signOut();
    }
  }

  List<Widget> get _screens => [
        DashboardScreen(key: ValueKey('dash_$_refreshKey')),
        StudentsScreen(key: ValueKey('students_$_refreshKey')),
        AttendanceScreen(key: ValueKey('att_$_refreshKey')),
        PaymentsScreen(key: ValueKey('pay_$_refreshKey')),
        SettingsScreen(
            key: ValueKey('set_$_refreshKey'), currentUser: _currentUser),
      ];

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          setState(() {
            if (_currentIndex == i) {
              _refreshKey++; // ريفرش إذا تم الضغط على نفس التاب
            } else {
              _currentIndex =
                  i; // الانتقال لتاب جديد سيعيد البناء تلقائياً لأنه لم يعد IndexedStack
            }
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'الطلبة',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner),
            label: 'حضور',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments),
            label: 'دفع',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'إعدادات',
          ),
        ],
      ),
    );
  }
}
