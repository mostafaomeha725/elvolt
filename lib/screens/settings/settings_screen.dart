import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/student_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  final AppUser? currentUser;
  const SettingsScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // معلومات المستخدم
          if (currentUser != null) ...[
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryLight,
                  child: Text(currentUser!.name[0],
                      style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold)),
                ),
                title: Text(currentUser!.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                subtitle: Text(currentUser!.email,
                    style: const TextStyle(fontFamily: 'Cairo')),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: currentUser!.isAdmin
                        ? AppTheme.primaryLight
                        : AppTheme.greenLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    currentUser!.isAdmin ? 'مدير' : 'مساعد',
                    style: TextStyle(
                      color: currentUser!.isAdmin
                          ? AppTheme.primary
                          : AppTheme.green,
                      fontFamily: 'Cairo',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // المجموعات
          const SectionHeader(title: 'المجموعات'),
          _GroupsSection(),
          const SizedBox(height: 16),

          if (currentUser?.isAdmin == true) ...[
            const SectionHeader(title: 'المدراء'),
            _AdminsSection(currentUser: currentUser!),
            const SizedBox(height: 16),
            const SectionHeader(title: 'المساعدون'),
            _AssistantsSection(currentUser: currentUser!),
            const SizedBox(height: 16),
          ],

          // تسجيل الخروج
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async => AuthService().signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج',
                  style: TextStyle(fontFamily: 'Cairo')),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== Groups Section ====================
class _GroupsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final svc = StudentService();
    return StreamBuilder<List<Group>>(
      stream: svc.groupsStream,
      builder: (context, snap) {
        final groups = snap.data ?? [];
        return Card(
          child: Column(
            children: [
              ...groups.map((g) => ListTile(
                    leading: const Icon(Icons.group, color: AppTheme.primary),
                    title: Text(g.name,
                        style: const TextStyle(fontFamily: 'Cairo')),
                    subtitle: Text(g.stage,
                        style:
                            const TextStyle(fontFamily: 'Cairo', fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined,
                              size: 20, color: AppTheme.primary),
                          onPressed: () => _editGroup(context, g),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 20, color: AppTheme.red),
                          onPressed: () async {
                            final confirm =
                                await showDeleteConfirmDialog(context, g.name);
                            if (confirm == true) await svc.deleteGroup(g.id);
                          },
                        ),
                      ],
                    ),
                  )),
              ListTile(
                leading: const Icon(Icons.add_circle, color: AppTheme.green),
                title: const Text('إضافة مجموعة جديدة',
                    style:
                        TextStyle(color: AppTheme.green, fontFamily: 'Cairo')),
                onTap: () => _addGroup(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addGroup(BuildContext context) async {
    String selectedStage = stages.first;
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) {
        var loading = false;
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('إضافة مجموعة',
                style: TextStyle(fontFamily: 'Cairo')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(labelText: 'اسم المجموعة'),
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'المرحلة'),
                  initialValue: selectedStage,
                  items: stages
                      .map((stage) => DropdownMenuItem(
                          value: stage,
                          child: Text(stage,
                              style: const TextStyle(fontFamily: 'Cairo'))))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => selectedStage = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (ctrl.text.trim().isEmpty) return;
                        setState(() => loading = true);
                        try {
                          await StudentService()
                              .addGroup(ctrl.text.trim(), stage: selectedStage);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'خطأ عند إضافة المجموعة: ${e.toString()}',
                                      style: const TextStyle(
                                          fontFamily: 'Cairo'))),
                            );
                          }
                        } finally {
                          if (ctx.mounted) setState(() => loading = false);
                        }
                      },
                child: loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('إضافة'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _editGroup(BuildContext context, Group group) async {
    String selectedStage = group.stage;
    final ctrl = TextEditingController(text: group.name);
    await showDialog(
      context: context,
      builder: (ctx) {
        var loading = false;
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('تعديل المجموعة',
                style: TextStyle(fontFamily: 'Cairo')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(labelText: 'اسم المجموعة'),
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'المرحلة'),
                  initialValue: selectedStage,
                  items: stages
                      .map((stage) => DropdownMenuItem(
                          value: stage,
                          child: Text(stage,
                              style: const TextStyle(fontFamily: 'Cairo'))))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => selectedStage = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (ctrl.text.trim().isEmpty) return;
                        setState(() => loading = true);
                        try {
                          await StudentService().updateGroup(
                              group.id, ctrl.text.trim(),
                              stage: selectedStage);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'خطأ عند تعديل المجموعة: ${e.toString()}',
                                      style: const TextStyle(
                                          fontFamily: 'Cairo'))),
                            );
                          }
                        } finally {
                          if (ctx.mounted) setState(() => loading = false);
                        }
                      },
                child: loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('حفظ'),
              ),
            ],
          );
        });
      },
    );
  }
}

// ==================== Admins Section ====================
class _AdminsSection extends StatelessWidget {
  final AppUser currentUser;
  const _AdminsSection({required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final svc = AuthService();
    return StreamBuilder<List<AppUser>>(
      stream: svc.adminsStream,
      builder: (context, snap) {
        final admins = snap.data ?? [];
        return Card(
          child: Column(
            children: [
              ...admins.map((a) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primaryLight,
                      child: Text(a.name[0],
                          style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text(a.name,
                        style: const TextStyle(
                            fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                    subtitle: Text(a.uid == currentUser.uid ? 'أنت' : a.email,
                        style:
                            const TextStyle(fontFamily: 'Cairo', fontSize: 12)),
                  )),
              ListTile(
                leading: const Icon(Icons.person_add, color: AppTheme.primary),
                title: const Text('إضافة مدير جديد',
                    style: TextStyle(
                        color: AppTheme.primary, fontFamily: 'Cairo')),
                onTap: () => _addAdmin(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addAdmin(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final adminPassCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مدير جديد',
            style: TextStyle(fontFamily: 'Cairo')),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم'),
                  validator: (v) => v!.isEmpty ? 'أدخل الاسم' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration:
                      const InputDecoration(labelText: 'البريد الإلكتروني'),
                  validator: (v) => !v!.contains('@') ? 'بريد غير صحيح' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'كلمة المرور للمدير الجديد'),
                  validator: (v) => v!.length < 6 ? 'على الأقل 6 أحرف' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await AuthService().createAdmin(
                    name: nameCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    password: passCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                          content: Text('خطأ: ${e.toString()}',
                              style: const TextStyle(fontFamily: 'Cairo'))),
                    );
                  }
                }
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }
}

// ==================== Assistants Section ====================
class _AssistantsSection extends StatelessWidget {
  final AppUser currentUser;
  const _AssistantsSection({required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final svc = AuthService();
    return StreamBuilder<List<AppUser>>(
      stream: svc.assistantsStream,
      builder: (context, snap) {
        final assistants = snap.data ?? [];
        return Card(
          child: Column(
            children: [
              ...assistants.map((a) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.greenLight,
                      child: Text(a.name[0],
                          style: const TextStyle(
                              color: AppTheme.green,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text(a.name,
                        style: const TextStyle(
                            fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                    subtitle: Text(a.email,
                        style:
                            const TextStyle(fontFamily: 'Cairo', fontSize: 12)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.red, size: 20),
                      onPressed: () async {
                        final confirm =
                            await showDeleteConfirmDialog(context, a.name);
                        if (confirm == true) await svc.deleteAssistant(a.uid);
                      },
                    ),
                  )),
              ListTile(
                leading: const Icon(Icons.person_add, color: AppTheme.green),
                title: const Text('إضافة مساعد جديد',
                    style:
                        TextStyle(color: AppTheme.green, fontFamily: 'Cairo')),
                onTap: () => _addAssistant(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addAssistant(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final adminPassCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مساعد جديد',
            style: TextStyle(fontFamily: 'Cairo')),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم'),
                  validator: (v) => v!.isEmpty ? 'أدخل الاسم' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration:
                      const InputDecoration(labelText: 'البريد الإلكتروني'),
                  validator: (v) => !v!.contains('@') ? 'بريد غير صحيح' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'كلمة المرور للمساعد الجديد'),
                  validator: (v) => v!.length < 6 ? 'على الأقل 6 أحرف' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await AuthService().createAssistant(
                    name: nameCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    password: passCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                          content: Text('خطأ: ${e.toString()}',
                              style: const TextStyle(fontFamily: 'Cairo'))),
                    );
                  }
                }
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }
}
