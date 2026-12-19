import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/movie.dart';
import '../../repositories/rating_repository.dart';
import '../../widgets/blurred_poster_header.dart';
import '../../widgets/star_rating.dart';
import '../trailer/trailer_screen.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.movie});

  final Movie movie;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final _ratings = RatingRepository(FirebaseAuth.instance.currentUser!.uid);

  int _rating = 0;
  bool _loadingTrailer = false;

  @override
  void initState() {
    super.initState();
    _loadRating();
  }

  Future<void> _loadRating() async {
    try {
      final rating = await _ratings.fetchRating(widget.movie.id);
      if (mounted) setState(() => _rating = rating);
    } catch (e) {
      debugPrint('Could not load rating: $e');
    }
  }

  Future<void> _rate(int rating) async {
    final previous = _rating;
    setState(() => _rating = rating); // show it immediately
    try {
      await _ratings.setRating(widget.movie.id, rating);
    } catch (e) {
      if (!mounted) return;
      setState(() => _rating = previous);
      _showMessage('Could not save your rating');
    }
  }

  Future<void> _playTrailer() async {
    setState(() => _loadingTrailer = true);
    try {
      await openTrailer(context, widget.movie);
    } finally {
      if (mounted) setState(() => _loadingTrailer = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(movie.title, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BlurredPosterHeader(
              movie: movie,
              height: 400,
              posterHeight: 320,
              blur: 20,
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    movie.genres.join(', '),
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    movie.description,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 30),
                  StarRating(rating: _rating, onRate: _rate, size: 32),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _loadingTrailer ? null : _playTrailer,
                    icon: const Icon(Icons.play_arrow, color: Colors.white),
                    label: Text(
                      _loadingTrailer ? 'Loading...' : 'Play Trailer',
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
