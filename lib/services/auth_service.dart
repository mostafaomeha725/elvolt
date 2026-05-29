import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // تسجيل الدخول
  Future<AppUser?> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user!;
      final userData = await getUserData(user.uid);
      if (userData != null) return userData;

      final fallbackUser = AppUser(
        uid: user.uid,
        name: user.email?.split('@').first ?? 'مستخدم',
        email: user.email ?? '',
        role: UserRole.assistant,
      );

      await _db.collection('users').doc(user.uid).set(
            fallbackUser.toFirestore(),
          );
      return fallbackUser;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      throw FirebaseAuthException(
          code: 'unknown', message: 'خطأ أثناء تسجيل الدخول: $e');
    }
  }

  // تسجيل الخروج
  Future<void> signOut() => _auth.signOut();

  // جلب بيانات المستخدم
  Future<AppUser?> getUserData(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  // بيانات المستخدم الحالي
  Future<AppUser?> get currentUserData async {
    if (currentUser == null) return null;
    final data = await getUserData(currentUser!.uid);
    if (data != null) return data;

    final user = currentUser!;
    final fallbackUser = AppUser(
      uid: user.uid,
      name: user.email?.split('@').first ?? 'مستخدم',
      email: user.email ?? '',
      role: UserRole.assistant,
    );

    await _db.collection('users').doc(user.uid).set(
          fallbackUser.toFirestore(),
        );
    return fallbackUser;
  }

  // Stream بيانات المستخدم الحالي
  Stream<AppUser?> get currentUserStream {
    if (currentUser == null) return Stream.value(null);
    return _db.collection('users').doc(currentUser!.uid).snapshots().map(
          (doc) => doc.exists ? AppUser.fromFirestore(doc) : null,
        );
  }

  Future<void> _createUserWithRole({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final currentAdmin = currentUser;
    if (currentAdmin == null) {
      throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'يجب تسجيل الدخول كأدمن لإنشاء حساب جديد');
    }

    final adminEmail = currentAdmin.email;
    if (adminEmail == null || adminEmail.isEmpty) {
      throw FirebaseAuthException(
          code: 'missing-admin-email',
          message: 'لا يمكن تحديد بريد المدير الحالي');
    }

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = Firebase.app('SecondaryAuthApp');
    } catch (e) {
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryAuthApp',
        options: Firebase.app().options,
      );
    }

    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    UserCredential? newUserCredential;
    User? newUser;
    try {
      newUserCredential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      newUser = newUserCredential.user;
      if (newUser == null) {
        throw FirebaseAuthException(
            code: 'user-creation-failed', message: 'فشل إنشاء المستخدم');
      }
    } catch (e) {
      rethrow;
    } finally {
      try {
        await secondaryAuth.signOut();
      } catch (_) {}
    }

    await _db.collection('users').doc(newUser.uid).set({
      'name': name,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // إنشاء مساعد جديد (أدمن فقط)
  Future<void> createAssistant({
    required String name,
    required String email,
    required String password,
  }) async {
    await _createUserWithRole(
      name: name,
      email: email,
      password: password,
      role: 'assistant',
    );
  }

  Future<void> createAdmin({
    required String name,
    required String email,
    required String password,
  }) async {
    await _createUserWithRole(
      name: name,
      email: email,
      password: password,
      role: 'admin',
    );
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // حذف مساعد
  Future<void> deleteAssistant(String uid) async {
    await _db.collection('users').doc(uid).delete();
    // ملحوظة: حذف الأكونت من Auth يحتاج Firebase Admin SDK (backend)
    // هنحذف البيانات من Firestore وتقدر تحذف الأكونت من Firebase Console
  }

  // جلب كل المساعدين
  Stream<List<AppUser>> get assistantsStream => _db
      .collection('users')
      .where('role', isEqualTo: 'assistant')
      .snapshots()
      .map(
        (s) => s.docs.map(AppUser.fromFirestore).toList(),
      );

  // جلب كل الادمنز
  Stream<List<AppUser>> get adminsStream =>
      _db.collection('users').where('role', isEqualTo: 'admin').snapshots().map(
            (s) => s.docs.map(AppUser.fromFirestore).toList(),
          );
}
