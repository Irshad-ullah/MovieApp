import 'package:firebase_database/firebase_database.dart';

/// User profiles stored at `users/{uid}`.
class UserRepository {
  UserRepository({FirebaseDatabase? database})
    : _db = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _db;

  Future<void> createProfile({
    required String uid,
    required String name,
    required String email,
  }) {
    return _db.ref('users/$uid').set({'name': name, 'email': email});
  }

  /// The user's display name, updated live ('' until one is stored).
  Stream<String> watchName(String uid) {
    return _db
        .ref('users/$uid/name')
        .onValue
        .map((event) => event.snapshot.value?.toString() ?? '');
  }
}
