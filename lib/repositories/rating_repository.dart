import 'package:firebase_database/firebase_database.dart';

/// Reads and writes one user's movie ratings at `ratings/{uid}/{movieId}`.
class RatingRepository {
  RatingRepository(this.uid, {FirebaseDatabase? database})
    : _db = database ?? FirebaseDatabase.instance;

  final String uid;
  final FirebaseDatabase _db;

  DatabaseReference get _ratingsRef => _db.ref('ratings/$uid');

  /// All ratings of the user: movieId -> 1..5.
  Future<Map<String, int>> fetchAll() async {
    final snapshot = await _ratingsRef.get();
    final value = snapshot.value;
    if (value is! Map) return {};

    final ratings = <String, int>{};
    value.forEach((movieId, entry) {
      final rating = _parseRating(entry);
      if (rating != null) ratings[movieId.toString()] = rating;
    });
    return ratings;
  }

  /// The user's rating for one movie, or 0 if not rated.
  Future<int> fetchRating(String movieId) async {
    final snapshot = await _ratingsRef.child(movieId).get();
    return _parseRating(snapshot.value) ?? 0;
  }

  Future<void> setRating(String movieId, int rating) {
    return _ratingsRef.child(movieId).set({
      'rating': rating,
      'ratedAt': ServerValue.timestamp,
    });
  }

  static int? _parseRating(Object? entry) {
    if (entry is Map && entry['rating'] is num) {
      return (entry['rating'] as num).toInt();
    }
    return null;
  }
}
