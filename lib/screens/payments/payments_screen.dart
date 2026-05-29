import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/data_services.dart';
import '../../services/student_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen>
    with TickerProviderStateMixin {
  final String _filter = 'all'; // all / paid / unpaid
  String? _selectedStage;
  String? _selectedGroupId; // null = no selection
  AppUser? _currentUser;
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  DateTime _selectedMonthYear = DateTime.now();

  late final Stream<List<Group>> _groupsStream;
  late final Stream<List<Student>> _studentsStream;
  late Stream<List<Payment>> _paymentsStream;

  String get _currentMonth {
    return '${_selectedMonthYear.year}-${_selectedMonthYear.month.toString().padLeft(2, '0')}';
  }

  String get _monthLabel {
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
    return '${months[_selectedMonthYear.month]} ${_selectedMonthYear.year}';
  }

  Future<void> _showMonthYearPicker() async {
    int tempYear = _selectedMonthYear.year;
    int tempMonth = _selectedMonthYear.month;

    final result = await showDialog<DateTime>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text('اختر الشهر والسنة',
                  style: TextStyle(fontFamily: 'Cairo')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios, size: 16),
                        onPressed: () => setDialogState(() => tempYear--),
                      ),
                      Text('$tempYear',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Cairo')),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward_ios, size: 16),
                        onPressed: () => setDialogState(() => tempYear++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: List.generate(12, (index) {
                      final m = index + 1;
                      final isSelected = tempMonth == m;
                      const monthNames = [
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
                      return InkWell(
                        onTap: () => setDialogState(() => tempMonth = m),
                        child: Container(
                          width: 60,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            monthNames[m],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color:
                                  isSelected ? Colors.white : AppTheme.primary,
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء',
                      style: TextStyle(fontFamily: 'Cairo')),
                ),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(ctx, DateTime(tempYear, tempMonth)),
                  child: const Text('اختيار',
                      style: TextStyle(fontFamily: 'Cairo')),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      if (mounted) {
        setState(() {
          _selectedMonthYear = result;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final studentSvc = StudentService();
    _groupsStream = studentSvc.groupsStream;
    _studentsStream = studentSvc.studentsStream;
    _paymentsStream = PaymentService().paymentsByDate(_selectedDate);
    _loadUser();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final u = await AuthService().currentUserData;
    if (mounted) setState(() => _currentUser = u);
  }

  @override
  Widget build(BuildContext context) {
    final paymentSvc = PaymentService();
    final studentSvc = StudentService();

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _showMonthYearPicker,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('الدفع — $_monthLabel',
                    style: const TextStyle(fontFamily: 'Cairo')),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_drop_down, color: Colors.white),
              ],
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,

          labelColor: Colors.blue, // لون النص النشط
          unselectedLabelColor: Colors.white, // لون النص غير النشط

          indicatorColor: Colors.blue,

          tabs: const [
            Tab(
              text: 'الشهر كامل',
              icon: Icon(Icons.calendar_month),
            ),
            Tab(
              text: 'عرض يومي',
              icon: Icon(Icons.date_range),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: TabBarView(
            controller: _tabController,
            children: [
              // التاب الأول: عرض الشهر كامل
              _buildMonthlyView(paymentSvc, studentSvc),
              // التاب الثاني: عرض يومي
              _buildDailyView(paymentSvc),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyView(
      PaymentService paymentSvc, StudentService studentSvc) {
    final canSeeSummary = _currentUser?.isAdmin == true;
    return StreamBuilder<List<Group>>(
      stream: _groupsStream,
      builder: (context, groupSnap) {
        final groups = groupSnap.data ?? [];
        final filteredGroups = _selectedStage == null
            ? groups
            : groups.where((g) => g.stage == _selectedStage).toList();

        return Column(
          children: [
            // بطاقة الإجمالي
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: !canSeeSummary
                  ? const Center(
                      child: Text(
                        'يمكنك تسجيل دفعات الطلبة هنا. الإحصائيات المالية والمجموعات الكاملة متاحة للمدير فقط.',
                        style: TextStyle(
                            color: Colors.white70, fontFamily: 'Cairo'),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : _selectedGroupId == null && _selectedStage == null
                      ? const Center(
                          child: Text('اختر مرحلة أو مجموعة لعرض الملخص',
                              style: TextStyle(
                                  color: Colors.white70, fontFamily: 'Cairo')))
                      : StreamBuilder<List<Student>>(
                          stream: _studentsStream,
                          builder: (context, studentsSnap) {
                            var students = studentsSnap.data ?? [];

                            // Local Filtering
                            if (_selectedGroupId != null &&
                                _selectedGroupId != 'all') {
                              students = students
                                  .where((s) => s.groupId == _selectedGroupId)
                                  .toList();
                            } else if (_selectedStage != null) {
                              final stageGroupIds = groups
                                  .where((g) => g.stage == _selectedStage)
                                  .map((g) => g.id)
                                  .toSet();
                              students = students
                                  .where((s) =>
                                      s.stage == _selectedStage ||
                                      stageGroupIds.contains(s.groupId))
                                  .toList();
                            }

                            return FutureBuilder<Set<String>>(
                              future: paymentSvc.paidStudentIds(_currentMonth),
                              builder: (context, paidSnap) {
                                final paidIds = paidSnap.data ?? {};
                                final paidStudents = students
                                    .where((s) => paidIds.contains(s.id))
                                    .toList();
                                final totalCollected =
                                    paidStudents.fold<double>(
                                        0, (sum, s) => sum + s.monthlyFee);
                                return Column(
                                  children: [
                                    const Text('إجمالي المحصل',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontFamily: 'Cairo')),
                                    Text(
                                        '${totalCollected.toStringAsFixed(0)} جنيه',
                                        style: const TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            fontFamily: 'Cairo')),
                                    Text(
                                        '${paidStudents.length} من ${students.length} طالب دفعوا',
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontFamily: 'Cairo')),
                                  ],
                                );
                              },
                            );
                          },
                        ),
            ),

            // فلتر المرحلة
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _GroupChip(
                    label: 'الكل',
                    selected: _selectedStage == null,
                    onTap: () => setState(() {
                      _selectedStage = null;
                      _selectedGroupId = null;
                    }),
                  ),
                  ...stages.map((stage) => _GroupChip(
                        label: stage,
                        selected: _selectedStage == stage,
                        onTap: () => setState(() {
                          if (_selectedStage == stage) {
                            _selectedStage = null;
                            _selectedGroupId = null;
                          } else {
                            _selectedStage = stage;
                            _selectedGroupId = null;
                          }
                        }),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // فلتر المجموعات
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _GroupChip(
                    label: 'الكل',
                    selected: _selectedGroupId == 'all',
                    onTap: () => setState(() => _selectedGroupId =
                        _selectedGroupId == 'all' ? null : 'all'),
                  ),
                  ...filteredGroups.map((g) => _GroupChip(
                        label: g.name,
                        selected: _selectedGroupId == g.id,
                        onTap: () => setState(() {
                          if (_selectedGroupId == g.id) {
                            _selectedGroupId = null;
                          } else {
                            _selectedGroupId = g.id;
                            _selectedStage = g.stage;
                          }
                        }),
                      )),
                ],
              ),
            ),

            // قائمة الطلبة مع حالة الدفع
            Expanded(
              child: Builder(builder: (context) {
                if (_selectedStage == null && _selectedGroupId == null) {
                  return const Center(
                      child: Text('اختر مرحلة أو مجموعة لعرض الطلبة',
                          style: TextStyle(fontFamily: 'Cairo')));
                }

                return StreamBuilder<List<Student>>(
                  stream: _studentsStream,
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    var students = snap.data!;

                    // Local Filtering
                    if (_selectedGroupId != null && _selectedGroupId != 'all') {
                      students = students
                          .where((s) => s.groupId == _selectedGroupId)
                          .toList();
                    } else if (_selectedStage != null) {
                      final stageGroupIds = groups
                          .where((g) => g.stage == _selectedStage)
                          .map((g) => g.id)
                          .toSet();
                      students = students
                          .where((s) =>
                              s.stage == _selectedStage ||
                              stageGroupIds.contains(s.groupId))
                          .toList();
                    }

                    return FutureBuilder<Set<String>>(
                      future: paymentSvc.paidStudentIds(_currentMonth),
                      builder: (context, paidSnap) {
                        final paidIds = paidSnap.data ?? {};
                        var filtered = students;
                        if (_filter == 'paid') {
                          filtered = students
                              .where((s) => paidIds.contains(s.id))
                              .toList();
                        }
                        if (_filter == 'unpaid') {
                          filtered = students
                              .where((s) => !paidIds.contains(s.id))
                              .toList();
                        }

                        if (filtered.isEmpty) {
                          return const EmptyState(
                              message: 'لا يوجد طلبة',
                              icon: Icons.people_outline);
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final s = filtered[i];
                            final paid = paidIds.contains(s.id);
                            return _PaymentTile(
                              student: s,
                              isPaid: paid,
                              month: _currentMonth,
                              currentUser: _currentUser,
                              onToggle: () => _togglePayment(s, paid),
                              onWhatsApp: () => _sendWhatsApp(s),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDailyView(PaymentService paymentSvc) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        children: [
          // اختيار التاريخ مع أسهم
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon:
                          const Icon(Icons.arrow_back_ios, color: Colors.white),
                      onPressed: () => setState(() {
                        _selectedDate =
                            _selectedDate.subtract(const Duration(days: 1));
                        _paymentsStream =
                            PaymentService().paymentsByDate(_selectedDate);
                      }),
                    ),
                    Column(
                      children: [
                        Text(
                          _formatDateArabic(_selectedDate),
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _getDayNameArabic(_selectedDate.weekday),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontFamily: 'Cairo',
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios,
                          color: Colors.white),
                      onPressed: () => setState(() {
                        _selectedDate =
                            _selectedDate.add(const Duration(days: 1));
                        _paymentsStream =
                            PaymentService().paymentsByDate(_selectedDate);
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // إحصائيات اليوم
          FutureBuilder<Map<String, dynamic>>(
            future: paymentSvc.dayPaymentStats(_selectedDate),
            builder: (context, snap) {
              final stats = snap.data ?? {};
              final count = stats['count'] ?? 0;
              final total = stats['total'] ?? 0.0;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.greenLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text('عدد الدفعات',
                            style: TextStyle(
                                color: Colors.grey,
                                fontFamily: 'Cairo',
                                fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('$count',
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                                color: AppTheme.green)),
                      ],
                    ),
                    Column(
                      children: [
                        const Text('الإجمالي',
                            style: TextStyle(
                                color: Colors.grey,
                                fontFamily: 'Cairo',
                                fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${total.toStringAsFixed(0)} جنيه',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                                color: AppTheme.green)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          // قائمة الدفعات في هذا اليوم
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'الدفعات اليوم',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          StreamBuilder<List<Payment>>(
            stream: _paymentsStream,
            builder: (context, snap) {
              final payments = snap.data ?? [];

              if (payments.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text(
                        'لا توجد دفعات في هذا اليوم',
                        style: TextStyle(
                            color: Colors.grey,
                            fontFamily: 'Cairo',
                            fontSize: 14),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: payments.length,
                itemBuilder: (ctx, i) {
                  final p = payments[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading:
                          const Icon(Icons.check_circle, color: AppTheme.green),
                      title: Text(
                        p.studentName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontFamily: 'Cairo'),
                      ),
                      subtitle: Text(
                        'سجله: ${p.recordedBy}',
                        style:
                            const TextStyle(fontFamily: 'Cairo', fontSize: 11),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${p.amount.toStringAsFixed(0)} جنيه',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                                color: AppTheme.green),
                          ),
                          Text(
                            _formatTime(p.paymentDate),
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _formatDateArabic(DateTime date) {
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
    return '${date.day} ${months[date.month]} ${date.year}';
  }

  String _getDayNameArabic(int weekday) {
    const days = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد'
    ];
    return days[weekday - 1];
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<bool?> _showConfirmDialog(
      {required String title, required String content}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo')),
        content: Text(content, style: const TextStyle(fontFamily: 'Cairo')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
  }

  Future<void> _togglePayment(Student student, bool isPaid) async {
    final svc = PaymentService();
    if (isPaid) {
      final confirm = await _showConfirmDialog(
        title: 'تأكيد إلغاء الدفع',
        content: 'هل أنت متأكد أنك تريد إزالة دفع ${student.name} لهذا الشهر؟',
      );
      if (confirm != true) return;

      await svc.removePayment(student.id, _currentMonth);
    } else {
      final confirm = await _showConfirmDialog(
        title: 'تأكيد الدفع',
        content: 'هل تريد تأكيد دفع ${student.name} لهذا الشهر؟',
      );
      if (confirm != true) return;

      await svc.recordPayment(
        studentId: student.id,
        studentName: student.name,
        amount: student.monthlyFee,
        month: _currentMonth,
        recordedBy: _currentUser?.name ?? 'مجهول',
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _sendWhatsApp(Student student) async {
    final phone = student.parentPhone.replaceAll(RegExp(r'\D'), '');
    final eg = phone.startsWith('0') ? '2$phone' : phone;
    final msg = Uri.encodeComponent(
        'السلام عليكم مع حضرتك اسيستنت مستر يوسف ظاظا مدرس الفيزياء، ${student.name} لم يسدد هذا الشهر برجاء السداد في أقرب وقت');
    final uri = Uri.parse('https://wa.me/$eg?text=$msg');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}

class _PaymentTile extends StatelessWidget {
  final Student student;
  final bool isPaid;
  final String month;
  final AppUser? currentUser;
  final VoidCallback onToggle;
  final VoidCallback onWhatsApp;
  const _PaymentTile({
    required this.student,
    required this.isPaid,
    required this.month,
    required this.currentUser,
    required this.onToggle,
    required this.onWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: StudentAvatar(student: student),
        title: Text(student.name,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        subtitle: Text(
          isPaid
              ? 'دفع ✓'
              : currentUser?.isAdmin == true
                  ? 'لم يدفع بعد · ${student.monthlyFee.toStringAsFixed(0)} جنيه'
                  : 'لم يسدد بعد',
          style: TextStyle(
              color: isPaid ? AppTheme.green : AppTheme.red,
              fontFamily: 'Cairo',
              fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isPaid)
              IconButton(
                icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                onPressed: onWhatsApp,
                tooltip: 'واتساب ولي الأمر',
              ),
            Switch(
              value: isPaid,
              onChanged: (_) => onToggle(),
              activeThumbColor: AppTheme.green,
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _GroupChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppTheme.primary : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : Colors.grey.shade700,
                fontFamily: 'Cairo',
                fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}

class FilteredPaymentsScreen extends StatefulWidget {
  final String title;
  final String month;
  final String filter; // 'paid' or 'unpaid'
  final AppUser? currentUser;

  const FilteredPaymentsScreen({
    super.key,
    required this.title,
    required this.month,
    required this.filter,
    required this.currentUser,
  });

  @override
  State<FilteredPaymentsScreen> createState() => _FilteredPaymentsScreenState();
}

class _FilteredPaymentsScreenState extends State<FilteredPaymentsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final paymentSvc = PaymentService();
    final studentSvc = StudentService();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'بحث عن طالب...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Student>>(
              stream: studentSvc.studentsStream,
              builder: (context, snap) {
                if (!snap.hasData)
                  return const Center(child: CircularProgressIndicator());
                var students = snap.data!;

                return FutureBuilder<Set<String>>(
                  future: paymentSvc.paidStudentIds(widget.month),
                  builder: (context, paidSnap) {
                    final paidIds = paidSnap.data ?? {};
                    var filtered = widget.filter == 'paid'
                        ? students.where((s) => paidIds.contains(s.id)).toList()
                        : students
                            .where((s) => !paidIds.contains(s.id))
                            .toList();

                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      filtered = filtered
                          .where((s) =>
                              s.name.toLowerCase().contains(q) ||
                              s.phone.contains(q))
                          .toList();
                    }

                    if (filtered.isEmpty) {
                      return const EmptyState(
                          message: 'لا يوجد طلبة', icon: Icons.people_outline);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final s = filtered[i];
                        final paid = paidIds.contains(s.id);
                        return _PaymentTile(
                          student: s,
                          isPaid: paid,
                          month: widget.month,
                          currentUser: widget.currentUser,
                          onToggle: () => _togglePayment(s, paid),
                          onWhatsApp: () => _sendWhatsApp(s),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showConfirmDialog(
      {required String title, required String content}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo')),
        content: Text(content, style: const TextStyle(fontFamily: 'Cairo')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
  }

  Future<void> _togglePayment(Student student, bool isPaid) async {
    final svc = PaymentService();
    if (isPaid) {
      final confirm = await _showConfirmDialog(
        title: 'تأكيد إلغاء الدفع',
        content: 'هل أنت متأكد أنك تريد إزالة دفع ${student.name} لهذا الشهر؟',
      );
      if (confirm != true) return;

      await svc.removePayment(student.id, widget.month);
    } else {
      final confirm = await _showConfirmDialog(
        title: 'تأكيد الدفع',
        content: 'هل تريد تأكيد دفع ${student.name} لهذا الشهر؟',
      );
      if (confirm != true) return;

      await svc.recordPayment(
        studentId: student.id,
        studentName: student.name,
        amount: student.monthlyFee,
        month: widget.month,
        recordedBy: widget.currentUser?.name ?? 'مجهول',
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _sendWhatsApp(Student student) async {
    final phone = student.parentPhone.replaceAll(RegExp(r'\D'), '');
    final eg = phone.startsWith('0') ? '2$phone' : phone;
    final msg = Uri.encodeComponent(
        'السلام عليكم مع حضرتك اسيستنت مستر يوسف ظاظا مدرس الفيزياء، ${student.name} لم يسدد هذا الشهر برجاء السداد في أقرب وقت');
    final uri = Uri.parse('https://wa.me/$eg?text=$msg');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}
