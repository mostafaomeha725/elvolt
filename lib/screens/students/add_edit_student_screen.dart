import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/student_service.dart';
import '../../utils/app_theme.dart';

class AddEditStudentScreen extends StatefulWidget {
  final Student? student;
  const AddEditStudentScreen({super.key, this.student});

  @override
  State<AddEditStudentScreen> createState() => _AddEditStudentScreenState();
}

class _AddEditStudentScreenState extends State<AddEditStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _parentPhoneCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _notesCtrl;
  String? _selectedStage;
  String? _selectedGroupId;
  String? _selectedGroupName;
  DateTime _registrationDate = DateTime.now();
  bool _loading = false;

  bool get _isEditing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _nameCtrl = TextEditingController(text: s?.name ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _parentPhoneCtrl = TextEditingController(text: s?.parentPhone ?? '');
    _feeCtrl = TextEditingController(text: s?.monthlyFee.toString() ?? '100');
    _notesCtrl = TextEditingController(text: s?.notes ?? '');
    _selectedStage = (s?.stage != null && s!.stage.isNotEmpty) ? s.stage : null;
    _selectedGroupId = s?.groupId;
    _selectedGroupName = s?.groupName;
    _registrationDate = s?.registrationDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _parentPhoneCtrl.dispose();
    _feeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedStage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('اختر المرحلة', style: TextStyle(fontFamily: 'Cairo'))),
      );
      return;
    }
    if (_selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('اختر المجموعة', style: TextStyle(fontFamily: 'Cairo'))),
      );
      return;
    }
    setState(() => _loading = true);
    final svc = StudentService();
    try {
      if (_isEditing) {
        await svc.updateStudent(widget.student!.id, {
          'name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'parentPhone': _parentPhoneCtrl.text.trim(),
          'groupId': _selectedGroupId,
          'groupName': _selectedGroupName,
          'stage': _selectedStage,
          'monthlyFee': double.tryParse(_feeCtrl.text) ?? 0,
          'notes': _notesCtrl.text.trim(),
          'searchName': _nameCtrl.text.trim().toLowerCase(),
        });
      } else {
        final student = Student(
          id: '',
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          parentPhone: _parentPhoneCtrl.text.trim(),
          groupId: _selectedGroupId!,
          groupName: _selectedGroupName!,
          stage: _selectedStage!,
          registrationDate: _registrationDate,
          monthlyFee: double.tryParse(_feeCtrl.text) ?? 0,
          notes: _notesCtrl.text.trim(),
        );
        await svc.addStudent(student);
      }

      // أوقف مؤشر التحميل قبل الإغلاق لضمان أن الواجهة لا تبقى في حالة تحميل
      if (mounted) setState(() => _loading = false);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      // إظهار رسالة خطأ للمستخدم إذا حدثت مشكلة غير متوقعة
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('حدث خطأ: ${e.toString()}',
                  style: const TextStyle(fontFamily: 'Cairo'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(_isEditing ? 'تعديل الطالب' : 'إضافة طالب جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildField('اسم الطالب', _nameCtrl, Icons.person,
                  validator: (v) => v!.isEmpty ? 'أدخل الاسم' : null),
              const SizedBox(height: 14),
              _buildField('رقم التليفون', _phoneCtrl, Icons.phone,
                  keyboardType: TextInputType.phone,
                  validator: (v) => v!.length < 11 ? 'رقم غير صحيح' : null),
              const SizedBox(height: 14),
              _buildField(
                  'رقم ولي الأمر', _parentPhoneCtrl, Icons.phone_in_talk,
                  keyboardType: TextInputType.phone,
                  validator: (v) => v!.length < 11 ? 'رقم غير صحيح' : null),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'المرحلة',
                  prefixIcon: Icon(Icons.school),
                ),
                items: stages
                    .map((stage) => DropdownMenuItem(
                        value: stage,
                        child: Text(stage,
                            style: const TextStyle(fontFamily: 'Cairo'))))
                    .toList(),
                initialValue: _selectedStage,
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _selectedStage = v;
                    _selectedGroupId = null;
                    _selectedGroupName = null;
                  });
                },
                validator: (v) => v == null ? 'اختر المرحلة' : null,
              ),
              const SizedBox(height: 14),
              // اختيار المجموعة
              StreamBuilder<List<Group>>(
                stream: StudentService().groupsStream,
                builder: (context, snap) {
                  final groups = snap.data ?? [];
                  final filteredGroups = _selectedStage == null
                      ? groups
                      : groups.where((g) => g.stage == _selectedStage).toList();
                  return DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'المجموعة',
                      prefixIcon: Icon(Icons.group),
                    ),
                    items: filteredGroups
                        .map((g) => DropdownMenuItem(
                            value: g.id,
                            child: Text(g.name,
                                style: const TextStyle(fontFamily: 'Cairo'))))
                        .toList(),
                    initialValue: _selectedGroupId,
                    onChanged: (v) {
                      final g = filteredGroups.firstWhere((g) => g.id == v);
                      setState(() {
                        _selectedGroupId = v;
                        _selectedGroupName = g.name;
                        _selectedStage = g.stage;
                      });
                    },
                    validator: (v) => v == null ? 'اختر المجموعة' : null,
                  );
                },
              ),
              const SizedBox(height: 14),
              // تاريخ التسجيل
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.calendar_today, color: AppTheme.primary),
                title: const Text('تاريخ التسجيل',
                    style: TextStyle(fontFamily: 'Cairo')),
                subtitle: Text(
                  '${_registrationDate.day}/${_registrationDate.month}/${_registrationDate.year}',
                  style: const TextStyle(
                      fontFamily: 'Cairo', fontWeight: FontWeight.bold),
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _registrationDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (d != null) setState(() => _registrationDate = d);
                },
              ),
              const SizedBox(height: 14),
              _buildField(
                  'المبلغ الشهري (جنيه)', _feeCtrl, Icons.monetization_on,
                  keyboardType: TextInputType.number,
                  validator: (v) => v!.isEmpty ? 'أدخل المبلغ' : null),
              const SizedBox(height: 14),
              _buildField('ملاحظات (اختياري)', _notesCtrl, Icons.notes,
                  maxLines: 3),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(_isEditing ? 'حفظ التعديلات' : 'إضافة الطالب'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, IconData icon,
      {TextInputType? keyboardType,
      String? Function(String?)? validator,
      int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: validator,
      style: const TextStyle(fontFamily: 'Cairo'),
    );
  }
}
