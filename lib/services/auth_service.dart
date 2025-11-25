import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Inscription d’un utilisateur
  Future<User?> register({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      // Créer l'utilisateur dans Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      User? user = result.user;

      if (user != null) {
        // Créer le document Firestore
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': name.trim(),
          'email': email.trim(),
          'phone': '',
          'location': '',
          'metier': '',
          'role': 'client',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return user;
    } on FirebaseAuthException catch (e) {
      print("❌ Erreur inscription : ${e.code} - ${e.message}");
      return null;
    } catch (e) {
      print("❌ Erreur générale inscription : $e");
      return null;
    }
  }

  /// Connexion sécurisée : ne se connecte que si Firestore existe
  Future<User?> login({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      User? user = result.user;
      if (user == null) return null;

      // Vérifier que Firestore contient le doc utilisateur
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        print("❌ Connexion annulée : utilisateur Auth existe mais pas dans Firestore");
        return null;
      }

      return user;
    } on FirebaseAuthException catch (e) {
      print("❌ Erreur connexion : ${e.code} - ${e.message}");
      return null;
    } catch (e) {
      print("❌ Erreur générale connexion : $e");
      return null;
    }
  }

  /// Déconnexion
  Future<void> signOut() async {
    await _auth.signOut();
  }
  Future<int> getReservationsCount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 0;

      final snapshot = await _firestore
          .collection('reservations')
          .where('userId', isEqualTo: user.uid)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      print("Erreur récupération nombre de réservations : $e");
      return 0;
    }
  }

  /// Utilisateur actuel
  User? get currentUser => _auth.currentUser;

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!doc.exists) return null;

      return doc.data() as Map<String, dynamic>;
    } catch (e) {
      print("❌ Erreur récupération Firestore : $e");
      return null;
    }
  }

  /// Mettre à jour les infos utilisateur
  Future<void> updateUserData({
    required String name,
    String? phone,
    String? location,
    String? metier,
  }) async {
    User? user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('users').doc(user.uid).set({
      'name': name.trim(),
      'phone': phone ?? '',
      'location': location ?? '',
      'metier': metier ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
