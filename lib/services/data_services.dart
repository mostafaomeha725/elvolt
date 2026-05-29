import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

// ==================== Attendance Service ====================
class AttendanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _col => _db.collection('attendance');

  // تسجيل حضور طالب
  Future<bool> recordAttendance({
    required String studentId,
    required String studentName,
    required String recordedBy,
    required bool isPaid,
  }) async {
    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // تحقق إنه مسجلش النهارده قبل كده
    final existing = await _col
        .where('studentId', isEqualTo: studentId)
        .where('dateStr', isEqualTo: todayStr)
        .get();

    if (existing.docs.isNotEmpty) return false; // مسجل قبل كده

    await _col.add({
      'studentId': studentId,
      'studentName': studentName,
      'date': Timestamp.fromDate(today),
      'dateStr': todayStr,
      'recordedBy': recordedBy,
      'isPaid': isPaid,
      'month': '${today.year}-${today.month.toString().padLeft(2, '0')}',
    });
    return true;
  }

  // سجل حضور طالب في شهر معين (تم تعديله للعمل بالذاكرة لتجنب مشاكل الفهرسة)
  Stream<List<AttendanceRecord>> studentAttendance(String studentId,
      {String? month}) {
    return _col.where('studentId', isEqualTo: studentId).snapshots().map((s) {
      var list = s.docs.map(AttendanceRecord.fromFirestore).toList();
      if (month != null) {
        list = list.where((r) {
          final mStr =
              '${r.date.year}-${r.date.month.toString().padLeft(2, '0')}';
          return mStr == month;
        }).toList();
      }
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  // آخر عمليات تسجيل الحضور النهارده
  Stream<List<AttendanceRecord>> get todayAttendance {
    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return _col
        .where('dateStr', isEqualTo: todayStr)
        .orderBy('date')
        .limit(20)
        .snapshots()
        .map((s) => s.docs.map(AttendanceRecord.fromFirestore).toList());
  }

  // تسجيلات الحضور في يوم معين
  Stream<List<AttendanceRecord>> attendanceByDate(DateTime date) {
    final dayStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _col
        .where('dateStr', isEqualTo: dayStr)
        .orderBy('date')
        .snapshots()
        .map((s) => s.docs.map(AttendanceRecord.fromFirestore).toList());
  }

  // إذا الطالب غاب الحصة السابقة
  Future<bool> missedPreviousSession(String studentId) async {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final yesterday = todayDate.subtract(const Duration(days: 1));

    final snap = await _col
        .where('studentId', isEqualTo: studentId)
        .where('date', isLessThan: Timestamp.fromDate(todayDate))
        .orderBy('date', descending: true)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return false;

    final lastDate = (snap.docs.first.data() as Map)['date'] as Timestamp;
    final lastDateOnly = DateTime(
      lastDate.toDate().year,
      lastDate.toDate().month,
      lastDate.toDate().day,
    );

    return lastDateOnly.isBefore(yesterday);
  }

  // آخر تاريخ حضور للطالب
  Future<DateTime?> getLastAttendanceDate(String studentId) async {
    final snap = await _col
        .where('studentId', isEqualTo: studentId)
        .orderBy('date', descending: true)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;

    final data = snap.docs.first.data() as Map;
    final date = data['date'] as Timestamp?;
    return date?.toDate();
  }

  // نسبة حضور طالب في شهر
  Future<Map<String, dynamic>> getAttendanceStats(
      String studentId, String month) async {
    final snap = await _col
        .where('studentId', isEqualTo: studentId)
        .where('month', isEqualTo: month)
        .get();
    return {
      'count': snap.docs.length,
      'records': snap.docs.map(AttendanceRecord.fromFirestore).toList(),
    };
  }

  // طلبة غائبين (أقل من N حضور في الشهر)
  Future<List<String>> getAbsentStudentIds(
      String month, int minAttendance) async {
    final snap = await _col.where('month', isEqualTo: month).get();
    final counts = <String, int>{};
    for (final doc in snap.docs) {
      final id = (doc.data() as Map)['studentId'] as String;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts.entries
        .where((e) => e.value < minAttendance)
        .map((e) => e.key)
        .toList();
  }
}

// ==================== Payment Service ====================
class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _col => _db.collection('payments');

  // تسجيل دفع
  Future<void> recordPayment({
    required String studentId,
    required String studentName,
    required double amount,
    required String month,
    required String recordedBy,
  }) async {
    // تحقق مافيش دفع قبل كده لنفس الشهر
    final existing = await _col
        .where('studentId', isEqualTo: studentId)
        .where('month', isEqualTo: month)
        .get();
    if (existing.docs.isNotEmpty) return;

    await _col.add({
      'studentId': studentId,
      'studentName': studentName,
      'amount': amount,
      'paymentDate': Timestamp.fromDate(DateTime.now()),
      'month': month,
      'recordedBy': recordedBy,
    });
  }

  // إلغاء الدفع
  Future<void> removePayment(String studentId, String month) async {
    final snap = await _col
        .where('studentId', isEqualTo: studentId)
        .where('month', isEqualTo: month)
        .get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  // هل الطالب دفع في الشهر ده؟
  Future<bool> hasPaid(String studentId, String month) async {
    final snap = await _col
        .where('studentId', isEqualTo: studentId)
        .where('month', isEqualTo: month)
        .get();
    return snap.docs.isNotEmpty;
  }

  // كل مدفوعات شهر
  Stream<List<Payment>> monthPayments(String month) => _col
      .where('month', isEqualTo: month)
      .orderBy('paymentDate', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Payment.fromFirestore).toList());

  // مدفوعات طالب
  Stream<List<Payment>> studentPayments(String studentId) => _col
      .where('studentId', isEqualTo: studentId)
      .orderBy('paymentDate', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Payment.fromFirestore).toList());

  // إجمالي مدفوعات الشهر
  Future<double> monthTotal(String month) async {
    final snap = await _col.where('month', isEqualTo: month).get();
    double total = 0;
    for (final doc in snap.docs) {
      total += ((doc.data() as Map)['amount'] ?? 0).toDouble();
    }
    return total;
  }

  // IDs الطلبة اللي دفعوا في شهر
  Future<Set<String>> paidStudentIds(String month) async {
    final snap = await _col.where('month', isEqualTo: month).get();
    return snap.docs
        .map((d) => (d.data() as Map)['studentId'] as String)
        .toSet();
  }

  // الدفعات في يوم معين
  Stream<List<Payment>> paymentsByDate(DateTime date) {
    final dayStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _col
        .orderBy('paymentDate', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Payment.fromFirestore).where((p) {
              final pDate = p.paymentDate;
              final pDateStr =
                  '${pDate.year}-${pDate.month.toString().padLeft(2, '0')}-${pDate.day.toString().padLeft(2, '0')}';
              return pDateStr == dayStr;
            }).toList());
  }

  // كل الأيام اللي فيها دفعات في الشهر
  Future<Set<String>> daysWithPayments(String month) async {
    final snap = await _col.where('month', isEqualTo: month).get();
    final days = <String>{};
    for (final doc in snap.docs) {
      final date = (doc.data() as Map)['paymentDate'] as Timestamp;
      final d = date.toDate();
      final dayStr =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      days.add(dayStr);
    }
    return days;
  }

  // عدد وإجمالي الدفعات في يوم معين
  Future<Map<String, dynamic>> dayPaymentStats(DateTime date) async {
    final dayStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final snap = await _col.get();

    final dayPayments = snap.docs.map(Payment.fromFirestore).where((p) {
      final pDate = p.paymentDate;
      final pDateStr =
          '${pDate.year}-${pDate.month.toString().padLeft(2, '0')}-${pDate.day.toString().padLeft(2, '0')}';
      return pDateStr == dayStr;
    }).toList();

    double total = 0;
    for (final p in dayPayments) {
      total += p.amount;
    }

    return {
      'count': dayPayments.length,
      'total': total,
      'payments': dayPayments,
    };
  }
}
