import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/trailer_service.dart';
import 'dart:ui';

class DetailsScreen extends StatefulWidget {
  final Map<String, dynamic> movie;

  const DetailsScreen({super.key, required this.movie});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  int currentRating = 0;
  final dbRef = FirebaseDatabase.instance.ref();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  bool isLoadingTrailer = false;

  @override
  void initState() {
    super.initState();
    fetchUserRating();
  }

  Future<void> fetchUserRating() async {
    final snapshot = await dbRef
        .child('ratings/$uid/${widget.movie['id']}')
        .get();
    if (snapshot.exists) {
      setState(() {
        currentRating = snapshot.child('rating').value as int;
      });
    }
  }

  Future<void> setRating(int rating) async {
    await dbRef.child('ratings/$uid/${widget.movie['id']}').set({
      "rating": rating,
      "ratedAt": ServerValue.timestamp,
    });
    setState(() {
      currentRating = rating;
    });
  }

  Future<void> playTrailer() async {
    setState(() => isLoadingTrailer = true);

    try {
      final trailerUrl = await TrailerService.fetchTrailerUrl(
        widget.movie['id'],
      );
      if (trailerUrl != null) {
        await TrailerService.launchTrailer(trailerUrl);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Trailer not available")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error launching trailer: $e")));
      }
    } finally {
      if (mounted) setState(() => isLoadingTrailer = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          movie['title'],
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Movie Image
            movie['image'] != null
                ? SizedBox(
                    height: 400,
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        //  Blurred background image
                        Image.network(
                          movie['image'],
                          width: double.infinity,
                          height: 400,
                          fit: BoxFit.cover,
                        ),

                        Positioned.fill(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              color: Colors.black.withOpacity(0.4),
                            ),
                          ),
                        ),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            movie['image'],
                            height: 320,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    height: 300,
                    color: Colors.grey,
                    child: const Center(
                      child: Icon(Icons.movie, size: 60, color: Colors.white),
                    ),
                  ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    movie['title'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Genres
                  Text(
                    movie['genres'].join(", "),
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const SizedBox(height: 16),

                  // Description
                  Text(
                    movie['description'],
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Rating stars
                  Row(
                    children: List.generate(5, (i) {
                      return IconButton(
                        onPressed: () => setRating(i + 1),
                        icon: Icon(
                          i < currentRating ? Icons.star : Icons.star_border,
                          color: Colors.yellow[700],
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),

                  // Play Trailer Button
                  ElevatedButton.icon(
                    onPressed: isLoadingTrailer ? null : playTrailer,
                    icon: const Icon(Icons.play_arrow, color: Colors.white),
                    label: Text(
                      isLoadingTrailer ? "Loading..." : "Play Trailer",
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
