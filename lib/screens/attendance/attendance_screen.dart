import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/data_services.dart';
import '../../services/student_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final MobileScannerController _scannerCtrl = MobileScannerController();

  bool _isCameraActive = false;
  bool _scanning = true;
  bool _processing = false;

  DateTime _selectedDate = DateTime.now();

  AppUser? _currentUser;
  late Stream<List<AttendanceRecord>> _attendanceStream;

  @override
  void initState() {
    super.initState();
    _attendanceStream = AttendanceService().attendanceByDate(_selectedDate);
    _loadUser();
  }

  Future<void> _loadUser() async {
    final u = await AuthService().currentUserData;

    if (mounted) {
      setState(() => _currentUser = u);
    }
  }

  @override
  void dispose() {
    _scannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_scanning || _processing) return;

    final barcode = capture.barcodes.firstOrNull;

    if (barcode == null || barcode.rawValue == null) return;

    final studentId = barcode.rawValue!;

    setState(() {
      _scanning = false;
      _processing = true;
    });

    try {
      final student = await StudentService().getStudent(studentId);
      if (!mounted) return;
      if (student == null) {
        _showResult(
          context,
          success: false,
          message: 'طالب غير موجود في النظام',
        );

        return;
      }

      final paymentSvc = PaymentService();

      final now = DateTime.now();

      final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      bool isPaid = await paymentSvc.hasPaid(studentId, month);
      final missedPrevious =
          await AttendanceService().missedPreviousSession(studentId);
      final lastAttendanceDate =
          await AttendanceService().getLastAttendanceDate(studentId);

      if (!mounted) return;

      final actionToTake = await _showAttendanceConfirmDialog(
        context,
        student,
        isPaid,
        lastAttendanceDate,
      );
      if (actionToTake == null || actionToTake == 0) {
        return;
      }

      if (actionToTake == 2 && !isPaid) {
        // Record payment
        await paymentSvc.recordPayment(
          studentId: studentId,
          studentName: student.name,
          amount: student.monthlyFee,
          month: month,
          recordedBy: _currentUser?.name ?? 'مجهول',
        );
        isPaid = true; // Now marked as paid
      }

      final recorded = await AttendanceService().recordAttendance(
        studentId: studentId,
        studentName: student.name,
        recordedBy: _currentUser?.name ?? 'مجهول',
        isPaid: isPaid,
      );

      if (!mounted) return;

      if (recorded) {
        _showStudentAttendanceDialog(
          context,
          student,
          isPaid,
          missedPrevious: missedPrevious,
        );
      } else {
        _showResult(
          context,
          success: false,
          message: '${student.name}\nمسجل حضوره اليوم بالفعل',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }

      Future.delayed(
        const Duration(seconds: 3),
        () {
          if (mounted) {
            setState(() => _scanning = true);
          }
        },
      );
    }
  }

  Future<int?> _showAttendanceConfirmDialog(
    BuildContext context,
    Student student,
    bool isPaid,
    DateTime? lastAttendanceDate,
  ) {
    String lastDateStr = 'لم يحضر من قبل';
    if (lastAttendanceDate != null) {
      final arabicDays = [
        'الاثنين',
        'الثلاثاء',
        'الأربعاء',
        'الخميس',
        'الجمعة',
        'السبت',
        'الأحد'
      ];
      final dayName = arabicDays[lastAttendanceDate.weekday - 1];
      lastDateStr =
          '$dayName ${lastAttendanceDate.year}-${lastAttendanceDate.month.toString().padLeft(2, '0')}-${lastAttendanceDate.day.toString().padLeft(2, '0')}';
    }

    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StudentAvatar(
              student: student,
              size: 64,
            ),
            const SizedBox(height: 12),
            Text(
              student.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
            ),
            Text(
              student.groupName,
              style: const TextStyle(
                color: Colors.grey,
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'آخر حضور: $lastDateStr',
              style: const TextStyle(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isPaid ? AppTheme.greenLight : AppTheme.redLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isPaid ? Icons.check_circle : Icons.money_off,
                    color: isPaid ? AppTheme.green : AppTheme.red,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPaid ? 'دفع هذا الشهر ✓' : 'لم يدفع بعد ✗',
                    style: TextStyle(
                      color: isPaid ? AppTheme.green : AppTheme.red,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo')),
          ),
          if (!isPaid)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, 2),
              child: const Text('تسجيل ودفع',
                  style: TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 1),
            child:
                const Text('تسجيل حضور', style: TextStyle(fontFamily: 'Cairo')),
          ),
        ],
      ),
    );
  }

  void _showStudentAttendanceDialog(
    BuildContext context,
    Student student,
    bool isPaid, {
    bool missedPrevious = false,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (missedPrevious) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.redLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppTheme.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الطالب غاب الحصة السابقة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.red,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            StudentAvatar(
              student: student,
              size: 64,
            ),
            const SizedBox(height: 12),
            Text(
              student.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
            ),
            Text(
              student.groupName,
              style: const TextStyle(
                color: Colors.grey,
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.greenLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: AppTheme.green,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'تم تسجيل الحضور ✓',
                    style: TextStyle(
                      color: AppTheme.green,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isPaid ? AppTheme.greenLight : AppTheme.redLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isPaid ? Icons.monetization_on : Icons.money_off,
                    color: isPaid ? AppTheme.green : AppTheme.red,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPaid ? 'دفع هذا الشهر ✓' : 'لم يدفع بعد ✗',
                    style: TextStyle(
                      color: isPaid ? AppTheme.green : AppTheme.red,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'تم',
              style: TextStyle(
                fontFamily: 'Cairo',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showResult(
    BuildContext context, {
    required bool success,
    required String message,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              success ? Icons.check_circle : Icons.error,
              color: success ? AppTheme.green : AppTheme.red,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تم'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final isToday = _selectedDate.year == today.year &&
        _selectedDate.month == today.month &&
        _selectedDate.day == today.day;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('تسجيل الحضور'),
            Text(
              _arabicDate(_selectedDate),
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white70,
                fontFamily: 'Cairo',
              ),
            ),
          ],
        ),
        actions: [
          if (_isCameraActive)
            IconButton(
              icon: Icon(
                _scanning ? Icons.flash_on : Icons.flash_off,
              ),
              onPressed: () {
                _scannerCtrl.toggleTorch();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (_isCameraActive)
            Container(
              height: 260,
              color: Colors.black,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  MobileScanner(
                    controller: _scannerCtrl,
                    onDetect: _onDetect,
                  ),
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppTheme.primary,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  if (_processing)
                    const CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() => _isCameraActive = false),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              height: 260,
              width: double.infinity,
              color: const Color(0xFF1E1E2C),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.qr_code_scanner,
                    size: 80,
                    color: Colors.white54,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'اضغط مسح لبدء قراءة QR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() => _isCameraActive = true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B44F6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ابدأ المسح',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.play_arrow, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              !_isCameraActive
                  ? 'الكاميرا متوقفة حالياً'
                  : _scanning
                      ? 'وجّه الكاميرا على QR code الكتاب'
                      : 'جاري المعالجة...',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontFamily: 'Cairo',
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const Divider(),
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
                      _attendanceStream =
                          AttendanceService().attendanceByDate(_selectedDate);
                    });
                  },
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text('عرض تسجيلات اليوم',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.bold)),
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
                  onPressed: isToday
                      ? null
                      : () {
                          setState(() {
                            _selectedDate =
                                _selectedDate.add(const Duration(days: 1));
                            _attendanceStream = AttendanceService()
                                .attendanceByDate(_selectedDate);
                          });
                        },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AttendanceRecord>>(
              stream: _attendanceStream,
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
                    message: 'لم يتم تسجيل أي حضور اليوم',
                    icon: Icons.qr_code_scanner_outlined,
                  );
                }

                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (ctx, i) {
                    final r = records[i];

                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppTheme.greenLight,
                        child: Icon(
                          Icons.check,
                          color: AppTheme.green,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        r.studentName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      subtitle: Text(
                        '${_formatTime(r.date)} · ${r.isPaid ? 'دفع ✓' : 'لم يدفع ✗'}',
                        style: TextStyle(
                          color: r.isPaid ? AppTheme.green : AppTheme.red,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.greenLight,
                          borderRadius: BorderRadius.circular(
                            20,
                          ),
                        ),
                        child: const Text(
                          'حاضر',
                          style: TextStyle(
                            color: AppTheme.green,
                            fontSize: 12,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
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
