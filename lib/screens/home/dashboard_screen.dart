import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/data_services.dart';
import '../../services/student_service.dart';
import '../../models/models.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../payments/payments_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Future<AppUser?> _currentUserFuture;

  @override
  void initState() {
    super.initState();
    _currentUserFuture = AuthService().currentUserData;
  }

  String get _currentMonth {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سنتر الدروس'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('تسجيل الخروج',
                      style: TextStyle(fontFamily: 'Cairo')),
                  content: const Text('هل تريد تسجيل الخروج؟',
                      style: TextStyle(fontFamily: 'Cairo')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('لا')),
                    ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('نعم')),
                  ],
                ),
              );
              if (confirm == true) await AuthService().signOut();
            },
          ),
        ],
      ),
      body: FutureBuilder<AppUser?>(
        future: _currentUserFuture,
        builder: (context, userSnap) {
          if (userSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = userSnap.data;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user != null) ...[
                  Text('أهلاً، ${user.name}',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo')),
                  Text(user.isAdmin ? 'المدير' : 'مساعد',
                      style: const TextStyle(
                          color: Colors.grey, fontFamily: 'Cairo')),
                  const SizedBox(height: 20),
                ],
                if (user?.isAdmin == true) ...[
                  _StatsGrid(month: _currentMonth, currentUser: user),
                  const SizedBox(height: 20),
                ] else ...[
                  const Card(
                    margin: EdgeInsets.only(bottom: 20),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'لوحة المساعد: يمكنك متابعة حضور اليوم وتسجيله، بينما تظل الإحصائيات والملخصات المالية للمدير فقط.',
                        style: TextStyle(fontFamily: 'Cairo'),
                      ),
                    ),
                  ),
                ],
                const SectionHeader(title: 'من حضر اليوم'),
                _TodayAttendanceList(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final String month;
  final AppUser? currentUser;
  const _StatsGrid({required this.month, required this.currentUser});

  // دالة مجمعة لجلب كافة الإحصائيات المالية والعددية دفعة واحدة بشكل متوازي
  Future<Map<String, dynamic>> _loadDashboardStats(int totalStudents) async {
    final paymentSvc = PaymentService();

    // تشغيل العمليات في نفس الوقت بدلاً من انتظار كل واحدة تلو الأخرى
    final results = await Future.wait([
      paymentSvc.paidStudentIds(month),
      paymentSvc.monthTotal(month),
    ]);

    final paidIds = results[0] as Set<String>;
    final totalMoney = results[1] as double;
    final paidCount = paidIds.length;

    return {
      'paid': paidCount,
      'unpaid': totalStudents - paidCount,
      'totalMoney': totalMoney,
    };
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Student>>(
      stream: StudentService().studentsStream,
      builder: (context, studentsSnap) {
        if (!studentsSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final totalStudents = studentsSnap.data?.length ?? 0;

        return FutureBuilder<Map<String, dynamic>>(
          // يتم تمرير عدد الطلاب الحالي للدالة لمنع الـ Nesting
          future: _loadDashboardStats(totalStudents),
          builder: (context, statsSnap) {
            final stats = statsSnap.data;
            final paid = stats?['paid'] ?? 0;
            final unpaid = stats?['unpaid'] ?? 0;
            final totalMoney = stats?['totalMoney'] ?? 0.0;

            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                StatCard(
                    title: 'إجمالي الطلبة',
                    value: '$totalStudents',
                    color: AppTheme.primary,
                    icon: Icons.people),
                StatCard(
                  title: 'دفعوا الشهر',
                  value: '$paid',
                  color: AppTheme.green,
                  icon: Icons.check_circle,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FilteredPaymentsScreen(
                          title: 'الطلبة الذين دفعوا',
                          month: month,
                          filter: 'paid',
                          currentUser: currentUser,
                        ),
                      ),
                    );
                  },
                ),
                StatCard(
                  title: 'لم يدفعوا',
                  value: '$unpaid',
                  color: AppTheme.red,
                  icon: Icons.cancel,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FilteredPaymentsScreen(
                          title: 'الطلبة الذين لم يدفعوا',
                          month: month,
                          filter: 'unpaid',
                          currentUser: currentUser,
                        ),
                      ),
                    );
                  },
                ),
                StatCard(
                    title: 'المحصل',
                    value: '${totalMoney.toStringAsFixed(0)} ج',
                    color: AppTheme.amber,
                    icon: Icons.account_balance_wallet),
              ],
            );
          },
        );
      },
    );
  }
}

class _TodayAttendanceList extends StatefulWidget {
  @override
  State<_TodayAttendanceList> createState() => _TodayAttendanceListState();
}

class _TodayAttendanceListState extends State<_TodayAttendanceList> {
  DateTime _selectedDate = DateTime.now();
  late Stream<List<AttendanceRecord>> _attendanceStream;

  @override
  void initState() {
    super.initState();
    _attendanceStream = AttendanceService().attendanceByDate(_selectedDate);
  }

  bool get _isToday {
    final today = DateTime.now();
    return _selectedDate.year == today.year &&
        _selectedDate.month == today.month &&
        _selectedDate.day == today.day;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios, size: 20),
                onPressed: () {
                  setState(() {
                    _selectedDate =
                        _selectedDate.subtract(const Duration(days: 1));
                  });
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text('عرض حضور اليوم',
                        style: TextStyle(
                            fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                    Text(
                      _arabicDate(_selectedDate),
                      style: const TextStyle(
                          fontFamily: 'Cairo', color: Colors.grey),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 20),
                onPressed: _isToday
                    ? null
                    : () {
                        setState(() {
                          _selectedDate =
                              _selectedDate.add(const Duration(days: 1));
                        });
                      },
              ),
            ],
          ),
        ),
        StreamBuilder<List<AttendanceRecord>>(
          stream: AttendanceService().attendanceByDate(_selectedDate),
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(
                child: Text(
                  'حدث خطأ في تحميل تسجيلات اليوم',
                  style: TextStyle(color: Colors.red, fontFamily: 'Cairo'),
                ),
              );
            }
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final records = snap.data ?? [];
            if (records.isEmpty) {
              return const EmptyState(
                  message: 'لا توجد تسجيلات اليوم',
                  icon: Icons.qr_code_scanner_outlined);
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              itemBuilder: (ctx, i) {
                final r = records[i];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.greenLight,
                      child: Icon(Icons.check, color: AppTheme.green, size: 20),
                    ),
                    title: Text(r.studentName,
                        style: const TextStyle(
                            fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${_formatTime(r.date)} · ${r.isPaid ? 'دفع ✓' : 'لم يدفع ✗'}',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: r.isPaid ? AppTheme.green : AppTheme.red,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.greenLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('حاضر',
                          style: TextStyle(
                              color: AppTheme.green,
                              fontSize: 12,
                              fontFamily: 'Cairo')),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  String _arabicDate(DateTime d) {
    const months = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];

    const days = [
      '',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد'
    ];

    return '${days[d.weekday]} ${d.day} ${months[d.month]} ${d.year}';
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:$minute';
  }
}
