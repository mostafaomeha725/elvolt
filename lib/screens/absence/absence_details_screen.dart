import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/data_services.dart';
import '../../services/student_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AbsenceDetailsScreen extends StatefulWidget {
  final String month;
  const AbsenceDetailsScreen({super.key, required this.month});

  @override
  State<AbsenceDetailsScreen> createState() => _AbsenceDetailsScreenState();
}

const int expectedSessions = 12;

class _AbsenceDetailsScreenState extends State<AbsenceDetailsScreen> {
  String _search = '';
  String _filter = 'all';

  Future<List<_AbsenceInfo>> _loadAbsenceInfo() async {
    final students = await StudentService().studentsStream.first;
    final result = <_AbsenceInfo>[];

    for (final student in students) {
      final stats = await AttendanceService()
          .getAttendanceStats(student.id, widget.month);
      final records = (stats['records'] as List<AttendanceRecord>).toList();
      records.sort((a, b) => b.date.compareTo(a.date));
      result.add(_AbsenceInfo(
          student: student,
          presentCount: stats['count'] as int,
          records: records));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الغياب')),
      body: FutureBuilder<List<_AbsenceInfo>>(
        future: _loadAbsenceInfo(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          final filtered = items.where((item) {
            if (_filter == 'critical' && item.presentCount >= 3) return false;
            if (_filter == 'low' && item.presentCount >= 8) return false;
            if (_search.isNotEmpty) {
              final q = _search.toLowerCase();
              if (!item.student.name.toLowerCase().contains(q) &&
                  !item.student.groupName.toLowerCase().contains(q)) {
                return false;
              }
            }
            return true;
          }).toList();

          final criticalCount =
              items.where((item) => item.presentCount < 3).length;
          final lowAttendance =
              items.where((item) => item.presentCount < 8).length;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                        child: StatCard(
                            title: 'إجمالي الطلبة',
                            value: '${items.length}',
                            color: AppTheme.primary,
                            icon: Icons.people)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: StatCard(
                            title: 'غياب كثير',
                            value: '$criticalCount',
                            color: AppTheme.red,
                            icon: Icons.dangerous)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: StatCard(
                            title: 'قليل الحضور',
                            value: '$lowAttendance',
                            color: AppTheme.amber,
                            icon: Icons.warning_amber_rounded)),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم الطالب أو المجموعة',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _search = value),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ReportFilterChip(
                        label: 'الكل',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all')),
                    const SizedBox(width: 8),
                    _ReportFilterChip(
                        label: 'غياب كثير',
                        selected: _filter == 'critical',
                        color: AppTheme.red,
                        onTap: () => setState(() => _filter = 'critical')),
                    const SizedBox(width: 8),
                    _ReportFilterChip(
                        label: 'قليل الحضور',
                        selected: _filter == 'low',
                        color: AppTheme.amber,
                        onTap: () => setState(() => _filter = 'low')),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text('لا توجد بيانات مطابقة',
                              style: TextStyle(fontFamily: 'Cairo')))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final lastSeen = item.records.isNotEmpty
                                ? '${item.records.first.date.day}/${item.records.first.date.month}/${item.records.first.date.year}'
                                : 'لا يوجد حضور';
                            final statusColor = item.presentCount >= 8
                                ? AppTheme.green
                                : item.presentCount >= 4
                                    ? AppTheme.amber
                                    : AppTheme.red;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        StudentAvatar(
                                            student: item.student, size: 40),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(item.student.name,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontFamily: 'Cairo')),
                                              Text(item.student.groupName,
                                                  style: const TextStyle(
                                                      color: Colors.grey,
                                                      fontSize: 12,
                                                      fontFamily: 'Cairo')),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _sendAbsenceWhatsApp(
                                              item.student),
                                          icon: const Icon(Icons.chat,
                                              color: Color(0xFF25D366)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(
                                                alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                              'حضور ${item.presentCount}',
                                              style: TextStyle(
                                                  color: statusColor,
                                                  fontFamily: 'Cairo')),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.redLight,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                              'غياب ${item.absentCount}',
                                              style: const TextStyle(
                                                  color: AppTheme.red,
                                                  fontFamily: 'Cairo')),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text('آخر حضور: $lastSeen',
                                        style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 12,
                                            color: Colors.grey)),
                                    const SizedBox(height: 8),
                                    if (item.records.isNotEmpty)
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: item.records.take(5).map((r) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${r.date.day}/${r.date.month} ${r.date.hour}:${r.date.minute.toString().padLeft(2, '0')}',
                                              style: const TextStyle(
                                                  fontFamily: 'Cairo',
                                                  fontSize: 12),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendAbsenceWhatsApp(Student student) async {
    final phone = student.parentPhone.replaceAll(RegExp(r'\D'), '');
    final eg = phone.startsWith('0') ? '2$phone' : phone;
    final msg = Uri.encodeComponent(
        'السلام عليكم مع حضرتك اسيستنت مستر يوسف ظاظا مدرس الفيزياء، ${student.name} غائب كثيراً هذا الشهر برجاء المتابعة');
    final uri = Uri.parse('https://wa.me/$eg?text=$msg');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}

class _AbsenceInfo {
  final Student student;
  final int presentCount;
  final List<AttendanceRecord> records;

  _AbsenceInfo(
      {required this.student,
      required this.presentCount,
      required this.records});

  int get absentCount => expectedSessions - presentCount;
}

class _ReportFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _ReportFilterChip(
      {required this.label,
      required this.selected,
      this.color = Colors.blue,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bgColor = selected ? color : Colors.white;
    final textColor = selected ? Colors.white : Colors.grey.shade700;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
                color: textColor,
                fontFamily: 'Cairo',
                fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}
