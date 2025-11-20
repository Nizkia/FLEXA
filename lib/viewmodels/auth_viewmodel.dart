import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class AuthViewModel {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String?> registerUser(UserModel user, String password) async {
    try {
      final userCred = await _auth.createUserWithEmailAndPassword(
        email: user.email,
        password: password,
      );
      final uid = userCred.user!.uid;

      // Step 1: Get and increment user counter
      final counterRef = _firestore.collection('counters').doc('user_counter');
      final counterSnap = await counterRef.get();

      int current = counterSnap.exists ? counterSnap['current'] as int : 0;
      int next = current + 1;

      String customID = 'U${next.toString().padLeft(3, '0')}'; // U001, U002...

      await counterRef.set({'current': next}); // update counter

      // Step 2: Store user data under UID, and custom ID as field
      await _firestore.collection('users').doc(uid).set({
        ...user.toMap(),
        'UserID': customID, // custom readable ID
      });

      for (final r in user.role) {
        if (r == 'customer') {
          await _firestore.collection('customers').doc(uid).set({'UserID': customID});
        } else if (r == 'serviceprov') {
          await _firestore.collection('serviceprov').doc(uid).set({
            'UserID': customID,
            'AvailStatus': false,
            'AvgRate': 0,
            'Position': '',
          });
        }
      }


      return null;
    } catch (e) {
      return e.toString();
    }
  }


  Future<String?> loginUser(String email, String password) async {
    try {
      final userCred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCred.user!.uid; // return UID
    } catch (e) {
      return null; // login failed
    }
  }

  Future<User?> getCurrentUser() async {
    return _auth.currentUser;
  }

  Future<void> createServiceProvDoc(String uid) async {
    final counterSnap = await _firestore.collection('counters').doc('user_counter').get();
    final customID = counterSnap.exists ? 'U${(counterSnap['current'] as int).toString().padLeft(3, '0')}' : uid;

    await _firestore.collection('serviceprov').doc(uid).set({
      'UserID': customID,
      'AvailStatus': false,  // ✅ save as bool, not string
      'AvgRate': 0,
      'Position': '',
      'BankAccNo': '',
      'BankProvider': '',
    });
  }



}
