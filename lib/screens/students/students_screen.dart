import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../../models/models.dart';
import '../../services/export_service.dart';
import '../../services/student_service.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'student_detail_screen.dart';
import 'add_edit_student_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedStage = 'all';
  String _selectedGroupId = 'all';
  String _searchQuery = '';
  bool _isExportingPdf = false;
  AppUser? _currentUser;

  late final Stream<List<Group>> _groupsStream;
  late final Stream<List<Student>> _studentsStream;

  @override
  void initState() {
    super.initState();
    final studentSvc = StudentService();
    _groupsStream = studentSvc.groupsStream;
    _studentsStream = studentSvc.studentsStream;
    _loadUser();
  }

  Future<void> _loadUser() async {
    final u = await AuthService().currentUserData;
    if (mounted) setState(() => _currentUser = u);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلبة'),
        actions: [
          IconButton(
            icon: _isExportingPdf
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf),
            tooltip: 'تصدير باركودات PDF',
            onPressed: _isExportingPdf ? null : _exportStudentBarcodesPdf,
          ),
        ],
      ),
      body: StreamBuilder<List<Group>>(
        stream: _groupsStream,
        builder: (context, groupSnap) {
          final groups = groupSnap.data ?? [];
          final filteredGroups = _selectedStage == 'all'
              ? groups
              : groups.where((g) => g.stage == _selectedStage).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'بحث عن طالب...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            })
                        : null,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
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
                      selected: _selectedStage == 'all',
                      onTap: () => setState(() {
                        _selectedStage = 'all';
                        _selectedGroupId = 'all';
                      }),
                    ),
                    ...stages.map((stage) => _GroupChip(
                          label: stage,
                          selected: _selectedStage == stage,
                          onTap: () => setState(() {
                            _selectedStage = stage;
                            _selectedGroupId = 'all';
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
                      onTap: () => setState(() => _selectedGroupId = 'all'),
                    ),
                    ...filteredGroups.map((g) => _GroupChip(
                          label: g.name,
                          selected: _selectedGroupId == g.id,
                          onTap: () => setState(() {
                            _selectedGroupId = g.id;
                            _selectedStage = g.stage;
                          }),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // قائمة الطلبة
              Expanded(
                child: StreamBuilder<List<Student>>(
                  stream: _studentsStream,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    var students = snap.data ?? [];

                    // فلترة على حسب المجموعة أو المرحلة
                    if (_selectedGroupId != 'all') {
                      students = students
                          .where((s) => s.groupId == _selectedGroupId)
                          .toList();
                    } else if (_selectedStage != 'all') {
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

                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      students = students
                          .where((s) =>
                              s.name.toLowerCase().contains(q) ||
                              s.phone.contains(q))
                          .toList();
                    }
                    if (students.isEmpty) {
                      return const EmptyState(
                          message: 'لا يوجد طلبة', icon: Icons.people_outline);
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: students.length,
                      itemBuilder: (ctx, i) => _StudentTile(
                        student: students[i],
                        currentUser: _currentUser,
                        onDelete: () => _deleteStudent(students[i]),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddEditStudentScreen())),
        icon: const Icon(Icons.person_add),
        label: const Text('إضافة طالب', style: TextStyle(fontFamily: 'Cairo')),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  Future<void> _exportStudentBarcodesPdf() async {
    setState(() => _isExportingPdf = true);
    try {
      final studentSvc = StudentService();

      var students = await studentSvc.studentsStream.first;
      final groups = await studentSvc.groupsStream.first;

      if (_selectedGroupId != 'all') {
        students =
            students.where((s) => s.groupId == _selectedGroupId).toList();
      } else if (_selectedStage != 'all') {
        final stageGroupIds = groups
            .where((g) => g.stage == _selectedStage)
            .map((g) => g.id)
            .toSet();
        students = students
            .where((s) =>
                s.stage == _selectedStage || stageGroupIds.contains(s.groupId))
            .toList();
      }

      final filteredStudents = _searchQuery.isNotEmpty
          ? students.where((s) {
              final q = _searchQuery.toLowerCase();
              return s.name.toLowerCase().contains(q) || s.phone.contains(q);
            }).toList()
          : students;

      if (filteredStudents.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('لا يوجد طلبة لتصدير الباركودات',
                style: TextStyle(fontFamily: 'Cairo')),
          ));
        }
        return;
      }

      final pdfBytes =
          await ExportService().createStudentBarcodesPdf(filteredStudents);
      final filename = 'barcodes_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes);
      final file = await ExportService()
          .saveBytesAsFile(pdfBytes, filename, subFolder: 'student_barcodes');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('تم حفظ PDF الباركود في ${file.path}',
              style: const TextStyle(fontFamily: 'Cairo')),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('حدث خطأ أثناء إنشاء ملف PDF',
              style: TextStyle(fontFamily: 'Cairo')),
        ));
      }
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  Future<void> _deleteStudent(Student student) async {
    final confirm = await showDeleteConfirmDialog(context, student.name);
    if (confirm == true) {
      await StudentService().deleteStudent(student.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('تم حذف ${student.name}',
                  style: const TextStyle(fontFamily: 'Cairo'))),
        );
      }
    }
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

class _StudentTile extends StatelessWidget {
  final Student student;
  final AppUser? currentUser;
  final VoidCallback onDelete;
  const _StudentTile(
      {required this.student,
      required this.currentUser,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => StudentDetailScreen(student: student)),
        ),
        leading: StudentAvatar(student: student),
        title: Text(student.name,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        subtitle: Text(
            '${student.groupName} · تسجيل: ${_formatDate(student.registrationDate)}',
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppTheme.primary, size: 20),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AddEditStudentScreen(student: student)),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: AppTheme.red, size: 20),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
