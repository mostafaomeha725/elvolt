import 'package:flutter_test/flutter_test.dart';
import 'package:center_app/models/models.dart';

void main() {
  test('Student initials for two-part name', () {
    final s = Student(
      id: '1',
      name: 'محمد علي',
      phone: '',
      parentPhone: '',
      groupId: '',
      groupName: '',
      stage: stages.first,
      registrationDate: DateTime.now(),
      monthlyFee: 0,
    );

    expect(s.initials, 'مع');
  });

  test('AppUser role getters', () {
    final admin = AppUser(
        uid: 'u1', name: 'Admin', email: 'a@x.com', role: UserRole.admin);
    final assistant = AppUser(
        uid: 'u2', name: 'Assist', email: 'b@x.com', role: UserRole.assistant);

    expect(admin.isAdmin, isTrue);
    expect(admin.isAssistant, isFalse);
    expect(assistant.isAssistant, isTrue);
    expect(assistant.isAdmin, isFalse);
  });
}
