import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Kullanıcı durumunu dinleme
  Stream<User?> get user => _auth.authStateChanges();

  // E-posta ile giriş
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          throw Exception('E-posta veya şifre hatalı.');
        default:
          throw Exception('Giriş yapılırken bir hata oluştu.');
      }
    }
  }

  // E-posta ile kayıt
  Future<User?> registerWithEmail(
      String email, String password, String fullName, String phone) async {
    try {
      // 1. Firebase Authentication'da kullanıcı oluştur
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      final User? user = result.user;

      print('Auth Başarılı: Kullanıcı UID: ${user?.uid}');

      if (user != null) {
        // 2. Firestore'a kullanıcı profili ekle
        print('Firestore\'a yazma deneniyor...');
        await _firestore.collection('users').doc(user.uid).set({
          'fullName': fullName,
          'email': email,
          'phoneNumber': phone,
          'createdAt': FieldValue.serverTimestamp(),
          'isAdmin': false,
          'role': 'member',
          'packages': [],
        });
        print(
            'Firestore\'a kullanıcı profili başarıyla yazıldı. UID: ${user.uid}');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuth Hatası: ${e.code}');
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('Bu e-posta adresi zaten kayıtlı.');
        case 'weak-password':
          throw Exception('Şifre en az 6 karakter olmalıdır.');
        default:
          throw Exception('Kayıt olurken bir hata oluştu: ${e.message}');
      }
    } catch (e) {
      // Firestore veya genel hataları yakala
      print('!!! GENEL HATA YAKALANDI (Muhtemelen Firestore) !!!');
      print('Hata Tipi: ${e.runtimeType}');
      print('Hata Mesajı: $e');

      throw Exception(
          'Kullanıcı profili oluşturulamadı. Konsolu kontrol edin.');
    }
  }

  // Şifre değiştirme
  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw Exception('Kullanıcı bulunamadı. Lütfen tekrar giriş yapın.');
      }

      final cred = EmailAuthProvider.credential(
          email: user.email!, password: currentPassword);

      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          throw Exception('Mevcut şifreniz hatalı.');
        case 'weak-password':
          throw Exception('Yeni şifre en az 6 karakter olmalıdır.');
        default:
          throw Exception('Şifre değiştirilirken bir hata oluştu.');
      }
    }
  }

  // Şifre sıfırlama e-postası gönder
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException {
      throw Exception('Bir hata oluştu. E-posta adresinizi kontrol edin.');
    }
  }

  // Çıkış yap
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
