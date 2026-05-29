import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:gal/gal.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/data_services.dart';
import '../../services/student_service.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'add_edit_student_screen.dart';

class StudentDetailScreen extends StatefulWidget {
  final Student student;
  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  final GlobalKey _qrKey = GlobalKey();

  AppUser? _currentUser;
  late String _selectedMonthYear;

  Student get student => widget.student;

  String get _monthLabel {
    final parts = _selectedMonthYear.split('-');
    if (parts.length != 2) return _selectedMonthYear;
    final y = parts[0];
    final m = int.tryParse(parts[1]) ?? 1;
    final arabicMonths = [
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
    return '${arabicMonths[m - 1]} $y';
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonthYear = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _loadUser();
  }

  Future<void> _showMonthYearPicker() async {
    final parts = _selectedMonthYear.split('-');
    int pickedYear = int.tryParse(parts[0]) ?? DateTime.now().year;

    final arabicMonths = [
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

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, size: 16),
                    onPressed: () {
                      setDialogState(() => pickedYear--);
                    },
                  ),
                  Text(pickedYear.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios, size: 16),
                    onPressed: () {
                      setDialogState(() => pickedYear++);
                    },
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 12,
                  itemBuilder: (ctx, i) {
                    final monthNum = i + 1;
                    final monthStr = monthNum.toString().padLeft(2, '0');
                    final isSelected =
                        _selectedMonthYear == '$pickedYear-$monthStr';

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedMonthYear = '$pickedYear-$monthStr';
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.primary.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          arabicMonths[i],
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.primary,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final paymentSvc = PaymentService();
    final attendanceSvc = AttendanceService();

    return Scaffold(
      appBar: AppBar(
        title: Text(student.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AddEditStudentScreen(student: student)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteStudent(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // بيانات الطالب
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    StudentAvatar(student: student, size: 64),
                    const SizedBox(height: 12),
                    Text(student.name,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Cairo')),
                    Text(student.groupName,
                        style: const TextStyle(
                            color: Colors.grey, fontFamily: 'Cairo')),
                    const SizedBox(height: 16),
                    _InfoRow(
                        icon: Icons.phone,
                        label: 'رقم الطالب',
                        value: student.phone),
                    _InfoRow(
                        icon: Icons.phone_in_talk,
                        label: 'ولي الأمر',
                        value: student.parentPhone),
                    _InfoRow(
                      icon: Icons.calendar_today,
                      label: 'تاريخ التسجيل',
                      value:
                          '${student.registrationDate.day}/${student.registrationDate.month}/${student.registrationDate.year}',
                    ),
                    _InfoRow(
                      icon: Icons.monetization_on,
                      label: 'المبلغ الشهري',
                      value: '${student.monthlyFee.toStringAsFixed(0)} جنيه',
                    ),
                    if (student.notes != null && student.notes!.isNotEmpty)
                      _InfoRow(
                          icon: Icons.notes,
                          label: 'ملاحظات',
                          value: student.notes!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // حالة الدفع
            FutureBuilder<bool>(
              future: paymentSvc.hasPaid(student.id, _selectedMonthYear),
              builder: (context, snap) {
                final paid = snap.data ?? false;
                return Card(
                  color: paid ? AppTheme.greenLight : AppTheme.redLight,
                  child: ListTile(
                    leading: Icon(paid ? Icons.check_circle : Icons.cancel,
                        color: paid ? AppTheme.green : AppTheme.red, size: 32),
                    title: Text(
                      paid
                          ? 'دفع مصاريف $_monthLabel ✓'
                          : 'لم يدفع مصاريف $_monthLabel',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          color: paid ? AppTheme.green : AppTheme.red),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // QR Code
            RepaintBoundary(
              key: _qrKey,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('QR Code الطالب',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Cairo')),
                      const Text('اطبعه وضعه على الكتاب',
                          style: TextStyle(
                              color: Colors.grey, fontFamily: 'Cairo')),
                      const SizedBox(height: 16),
                      QrImageView(
                        data: student.id,
                        version: QrVersions.auto,
                        size: 200,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Text(student.name,
                          style: const TextStyle(
                              fontSize: 14,
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.bold)),
                      Text(student.groupName,
                          style: const TextStyle(
                              color: Colors.grey, fontFamily: 'Cairo')),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _saveQrImage(context),
                    icon: const Icon(Icons.save_alt),
                    label: const Text('حفظ الباركود',
                        style: TextStyle(fontFamily: 'Cairo')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // أزرار الإجراءات
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openWhatsApp(student.phone),
                    icon: const Icon(Icons.chat),
                    label: const Text('واتساب',
                        style: TextStyle(fontFamily: 'Cairo')),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openWhatsApp(student.parentPhone),
                    icon: const Icon(Icons.phone_in_talk),
                    label: const Text('ولي الأمر',
                        style: TextStyle(fontFamily: 'Cairo')),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // أزرار للدفع وتسجيل الحضور مع تأكيد
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handlePay(context),
                    icon: const Icon(Icons.monetization_on),
                    label: const Text('تسجيل دفع',
                        style: TextStyle(fontFamily: 'Cairo')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleAttendance(context),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('تسجيل حضور',
                        style: TextStyle(fontFamily: 'Cairo')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // سجل الحضور
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionHeader(title: 'سجل الحضور'),
                TextButton.icon(
                  onPressed: _showMonthYearPicker,
                  icon:
                      const Icon(Icons.calendar_month, color: AppTheme.primary),
                  label: Text(_monthLabel,
                      style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary)),
                ),
              ],
            ),
            StreamBuilder<List<AttendanceRecord>>(
              stream: attendanceSvc.studentAttendance(student.id,
                  month: _selectedMonthYear),
              builder: (context, snap) {
                final records = snap.data ?? [];
                if (records.isEmpty) {
                  return EmptyState(
                      message: 'لا توجد تسجيلات في $_monthLabel',
                      icon: Icons.calendar_today);
                }
                return Column(
                  children: records
                      .map((r) => ListTile(
                            leading: const Icon(Icons.check_circle,
                                color: AppTheme.green),
                            title: Text(_formatDate(r.date),
                                style: const TextStyle(fontFamily: 'Cairo')),
                            trailing: Text(
                              _formatTime(r.date),
                              style: const TextStyle(
                                  fontFamily: 'Cairo', color: Colors.grey),
                            ),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${_dayName(d.weekday)} ${d.day}/${d.month}/${d.year}';

  String _formatTime(DateTime d) {
    final hour = d.hour;
    final minute = d.minute.toString().padLeft(2, '0');
    final amPm = hour >= 12 ? 'م' : 'ص';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:$minute $amPm';
  }

  String _dayName(int w) => [
        '',
        'الاثنين',
        'الثلاثاء',
        'الأربعاء',
        'الخميس',
        'الجمعة',
        'السبت',
        'الأحد'
      ][w];

  Future<void> _loadUser() async {
    final u = await AuthService().currentUserData;
    if (!mounted) return;
    setState(() => _currentUser = u);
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

  Future<void> _handlePay(BuildContext ctx) async {
    final confirm = await _showConfirmDialog(
      title: 'تأكيد الدفع',
      content:
          'هل أنت متأكد أنك تريد تسجيل دفع مصاريف $_monthLabel لـ ${student.name}?',
    );
    if (confirm != true) return;

    try {
      final month = _selectedMonthYear;
      await PaymentService().recordPayment(
        studentId: student.id,
        studentName: student.name,
        amount: student.monthlyFee,
        month: month,
        recordedBy: _currentUser?.name ?? 'مجهول',
      );
      if (!ctx.mounted) return;
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content:
              Text('تم تسجيل الدفع', style: TextStyle(fontFamily: 'Cairo'))));
      setState(() {});
    } catch (e) {
      if (!ctx.mounted) return;
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content:
              Text('فشل تسجيل الدفع', style: TextStyle(fontFamily: 'Cairo'))));
    }
  }

  Future<void> _handleAttendance(BuildContext ctx) async {
    final confirm = await _showConfirmDialog(
      title: 'تأكيد الحضور',
      content: 'هل تريد تسجيل حضور ${student.name} الآن؟',
    );
    if (confirm != true) return;

    try {
      final month = _selectedMonthYear;
      final isPaid = await PaymentService().hasPaid(student.id, month);
      final recorded = await AttendanceService().recordAttendance(
        studentId: student.id,
        studentName: student.name,
        recordedBy: _currentUser?.name ?? 'مجهول',
        isPaid: isPaid,
      );
      if (!ctx.mounted) return;
      if (recorded) {
        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
            content: Text('تم تسجيل الحضور',
                style: TextStyle(fontFamily: 'Cairo'))));
        setState(() {});
      } else {
        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
            content: Text('مسجل حضوره اليوم بالفعل',
                style: TextStyle(fontFamily: 'Cairo'))));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content:
              Text('فشل تسجيل الحضور', style: TextStyle(fontFamily: 'Cairo'))));
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    final eg = cleaned.startsWith('0') ? '2$cleaned' : cleaned;
    final uri = Uri.parse('https://wa.me/$eg');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<bool> _requestSavePermission() async {
    if (Platform.isAndroid) {
      // Request both legacy storage and scoped media permissions where applicable.
      final statuses = await [Permission.storage, Permission.photos].request();
      final storageGranted = statuses[Permission.storage]?.isGranted == true;
      final photosGranted = statuses[Permission.photos]?.isGranted == true;
      return storageGranted || photosGranted;
    }
    if (Platform.isIOS) {
      final status = await Permission.photos.request();
      return status.isGranted;
    }
    return true;
  }

  Future<void> _saveQrImage(BuildContext context) async {
    try {
      final granted = await _requestSavePermission();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('يجب منح الإذن لحفظ الصورة في الهاتف',
                  style: TextStyle(fontFamily: 'Cairo'))));
        }
        return;
      }

      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('فشل الحصول على عنصر الباركود',
                  style: TextStyle(fontFamily: 'Cairo'))));
        }
        return;
      }

      if (!context.mounted) return;
      final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
      final image = await boundary.toImage(pixelRatio: devicePixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('فشل تحويل الصورة إلى بيانات',
                  style: TextStyle(fontFamily: 'Cairo'))));
        }
        return;
      }

      final tempDir = Directory.systemTemp;
      final filename =
          'barcode_${student.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$filename');
      await file.writeAsBytes(bytes);

      bool success = false;
      try {
        await Gal.putImage(file.path, album: 'CenterApp');
        success = true;
      } catch (e) {}
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            success == true
                ? 'تم حفظ الباركود في معرض الصور'
                : 'فشل حفظ الباركود، حاول مرة أخرى',
            style: const TextStyle(fontFamily: 'Cairo'),
          ),
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('حدث خطأ أثناء حفظ الصورة',
                style: TextStyle(fontFamily: 'Cairo'))));
      }
    }
  }

  Future<void> _deleteStudent(BuildContext context) async {
    final confirm = await showDeleteConfirmDialog(context, student.name);
    if (confirm == true) {
      await StudentService().deleteStudent(student.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  color: Colors.grey, fontFamily: 'Cairo', fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
