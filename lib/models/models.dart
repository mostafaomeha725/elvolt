import 'package:cloud_firestore/cloud_firestore.dart';

const List<String> stages = ['الصف الثاني', 'الصف الثالث'];

// ==================== Student Model ====================
class Student {
  final String id;
  final String name;
  final String phone;
  final String parentPhone;
  final String groupId;
  final String groupName;
  final String stage;
  final DateTime registrationDate;
  final double monthlyFee;
  final String? notes;

  Student({
    required this.id,
    required this.name,
    required this.phone,
    required this.parentPhone,
    required this.groupId,
    required this.groupName,
    required this.stage,
    required this.registrationDate,
    required this.monthlyFee,
    this.notes,
  });

  factory Student.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Student(
      id: doc.id,
      name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      parentPhone: d['parentPhone'] ?? '',
      groupId: d['groupId'] ?? '',
      groupName: d['groupName'] ?? '',
      stage: d['stage'] ?? '',
      registrationDate: (d['registrationDate'] as Timestamp).toDate(),
      monthlyFee: (d['monthlyFee'] ?? 0).toDouble(),
      notes: d['notes'],
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'phone': phone,
        'parentPhone': parentPhone,
        'groupId': groupId,
        'groupName': groupName,
        'stage': stage,
        'registrationDate': Timestamp.fromDate(registrationDate),
        'monthlyFee': monthlyFee,
        'notes': notes,
        'searchName': name.toLowerCase(),
      };

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return parts[0][0] + parts[1][0];
    return parts[0].isNotEmpty ? parts[0][0] : '؟';
  }
}

// ==================== Group Model ====================
class Group {
  final String id;
  final String name;
  final String stage;
  final String? description;

  Group(
      {required this.id,
      required this.name,
      required this.stage,
      this.description});

  factory Group.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Group(
      id: doc.id,
      name: d['name'] ?? '',
      stage: d['stage'] ?? stages.first,
      description: d['description'],
    );
  }

  Map<String, dynamic> toFirestore() =>
      {'name': name, 'stage': stage, 'description': description};
}

// ==================== AppUser Model ====================
enum UserRole { admin, assistant }

class AppUser {
  final String uid;
  final String name;
  final String email;
  final UserRole role;

  AppUser(
      {required this.uid,
      required this.name,
      required this.email,
      required this.role});

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      role: d['role'] == 'admin' ? UserRole.admin : UserRole.assistant,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'role': role == UserRole.admin ? 'admin' : 'assistant',
      };

  bool get isAdmin => role == UserRole.admin;

  bool get isAssistant => role == UserRole.assistant;
}

// ==================== Attendance Model ====================
class AttendanceRecord {
  final String id;
  final String studentId;
  final String studentName;
  final DateTime date;
  final String recordedBy;
  final bool isPaid;

  AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.date,
    required this.recordedBy,
    required this.isPaid,
  });

  factory AttendanceRecord.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AttendanceRecord(
      id: doc.id,
      studentId: d['studentId'] ?? '',
      studentName: d['studentName'] ?? '',
      date: (d['date'] as Timestamp).toDate(),
      recordedBy: d['recordedBy'] ?? '',
      isPaid: d['isPaid'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'studentName': studentName,
        'date': Timestamp.fromDate(date),
        'recordedBy': recordedBy,
        'isPaid': isPaid,
        'month': '${date.year}-${date.month.toString().padLeft(2, '0')}',
      };
}

// ==================== Payment Model ====================
class Payment {
  final String id;
  final String studentId;
  final String studentName;
  final double amount;
  final DateTime paymentDate;
  final String month;
  final String recordedBy;

  Payment({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.amount,
    required this.paymentDate,
    required this.month,
    required this.recordedBy,
  });

  factory Payment.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Payment(
      id: doc.id,
      studentId: d['studentId'] ?? '',
      studentName: d['studentName'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      paymentDate: (d['paymentDate'] as Timestamp).toDate(),
      month: d['month'] ?? '',
      recordedBy: d['recordedBy'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'studentName': studentName,
        'amount': amount,
        'paymentDate': Timestamp.fromDate(paymentDate),
        'month': month,
        'recordedBy': recordedBy,
      };
}
