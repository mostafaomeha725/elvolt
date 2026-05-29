import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class StudentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _students => _db.collection('students');
  CollectionReference get _groups => _db.collection('groups');

  // ==================== الطلبة ====================

  // جلب كل الطلبة
  Stream<List<Student>> get studentsStream => _students
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Student.fromFirestore).toList());

  // جلب طلبة مجموعة معينة
  Stream<List<Student>> studentsByGroup(String groupId) =>
      _students.where('groupId', isEqualTo: groupId).snapshots().map((s) {
        final list = s.docs.map(Student.fromFirestore).toList();
        list.sort((a, b) => a.name.compareTo(b.name));
        return list;
      });

  // جلب طلبة مرحلة معينة
  Stream<List<Student>> studentsByStage(String stage) =>
      _students.where('stage', isEqualTo: stage).snapshots().map((s) {
        final list = s.docs.map(Student.fromFirestore).toList();
        list.sort((a, b) => a.name.compareTo(b.name));
        return list;
      });

  // جلب طالب بالـ ID
  Future<Student?> getStudent(String id) async {
    final doc = await _students.doc(id).get();
    if (!doc.exists) return null;
    return Student.fromFirestore(doc);
  }

  // إضافة طالب
  Future<String> addStudent(Student student) async {
    final doc = await _students.add(student.toFirestore());
    return doc.id;
  }

  // تعديل طالب
  Future<void> updateStudent(String id, Map<String, dynamic> data) async {
    await _students.doc(id).update(data);
  }

  // حذف طالب
  Future<void> deleteStudent(String id) async {
    // حذف الطالب وكل سجلات الحضور والدفع الخاصة بيه
    final batch = _db.batch();
    batch.delete(_students.doc(id));

    // حذف سجلات الحضور
    final attendance = await _db
        .collection('attendance')
        .where('studentId', isEqualTo: id)
        .get();
    for (final doc in attendance.docs) {
      batch.delete(doc.reference);
    }

    // حذف سجلات الدفع
    final payments = await _db
        .collection('payments')
        .where('studentId', isEqualTo: id)
        .get();
    for (final doc in payments.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // البحث عن طالب
  Future<List<Student>> searchStudents(String query) async {
    final lower = query.toLowerCase();
    final snap = await _students
        .where('searchName', isGreaterThanOrEqualTo: lower)
        .where('searchName', isLessThanOrEqualTo: '$lower\uf8ff')
        .get();
    return snap.docs.map(Student.fromFirestore).toList();
  }

  // إجمالي عدد الطلبة
  Future<int> get totalStudents async {
    final snap = await _students.count().get();
    return snap.count ?? 0;
  }

  // ==================== المجموعات ====================

  Stream<List<Group>> get groupsStream => _groups
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Group.fromFirestore).toList());

  Future<void> addGroup(String name,
      {required String stage, String? description}) async {
    await _groups
        .add({'name': name, 'stage': stage, 'description': description});
  }

  Future<void> deleteGroup(String id) async {
    await _groups.doc(id).delete();
  }

  Future<void> updateGroup(String id, String name,
      {required String stage}) async {
    await _groups.doc(id).update({'name': name, 'stage': stage});
  }
}
