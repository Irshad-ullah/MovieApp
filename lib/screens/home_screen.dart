import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/movies_service.dart';
import '../services/api_movie_service.dart';
import 'details_screen.dart';
import 'wrapper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final dbRef = FirebaseDatabase.instance.ref();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  List<Map<String, dynamic>> movies = [];
  List<Map<String, dynamic>> recommendedMovies = [];
  Map<String, int> userRatings = {};
  String userName = ""; // Store user's name

  bool isLoading = true;
  bool isSearching = false;
  String selectedGenre = 'All';

  final TextEditingController _searchController = TextEditingController();
  Map<String, dynamic>? randomPosterMovie;

  @override
  void initState() {
    super.initState();
    fetchUserNameAndMovies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchUserNameAndMovies() async {
    setState(() => isLoading = true);
    try {
      //  Fetch user name from Firebase
      final snapshotName = await dbRef.child('users/$uid/name').get();
      if (snapshotName.exists) {
        userName = snapshotName.value.toString();
      }

      //  Fetch popular movies from TMDB
      final fetchedMovies = await MovieService.fetchPopularMovies(pages: 5);

      //  Fetch user ratings from Firebase
      final snapshotRatings = await dbRef.child('ratings/$uid').get();
      Map<String, int> ratingsMap = {};
      if (snapshotRatings.exists) {
        final data = Map<String, dynamic>.from(snapshotRatings.value as Map);
        data.forEach((key, value) {
          ratingsMap[key] = value['rating'];
        });
      }

      //  Random movie for banner
      final random = Random();
      final bannerMovie = fetchedMovies.isNotEmpty
          ? fetchedMovies[random.nextInt(fetchedMovies.length)]
          : null;

      //  Get recommendations
      List<Map<String, dynamic>> recommendations = [];
      if (ratingsMap.isEmpty) {
        recommendations = fetchedMovies.take(10).toList();
      } else {
        try {
          recommendations = await ApiMovieService.fetchRecommendedMovies(
            ratingsMap,
            fetchedMovies,
          );
        } catch (e) {
          debugPrint("ML API error: $e");
          recommendations = fetchedMovies.take(10).toList();
        }
      }

      setState(() {
        movies = fetchedMovies;
        userRatings = ratingsMap;
        recommendedMovies = recommendations;
        randomPosterMovie = bannerMovie;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint("Fetch error: $e");
    }
  }

  Future<void> updateRating(String movieId, int rating) async {
    await dbRef.child('ratings/$uid/$movieId').set({
      "rating": rating,
      "timestamp": ServerValue.timestamp,
    });

    setState(() {
      userRatings[movieId] = rating;
    });

    // Fetch updated recommendations
    try {
      final newRecommendations = await ApiMovieService.fetchRecommendedMovies(
        userRatings,
        movies,
      );
      setState(() {
        recommendedMovies = newRecommendations;
      });
    } catch (e) {
      debugPrint("ML API error: $e");
      setState(() {
        recommendedMovies = movies.take(10).toList();
      });
    }
  }

  List<String> getAllGenres() {
    final set = <String>{};
    for (var movie in movies) {
      set.addAll(List<String>.from(movie['genres']));
    }
    return ['All', ...set];
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final filteredMovies = movies.where((movie) {
      final matchesGenre =
          selectedGenre == 'All' || movie['genres'].contains(selectedGenre);
      final matchesSearch = movie['title'].toLowerCase().contains(
        _searchController.text.toLowerCase(),
      );
      return matchesGenre && matchesSearch;
    }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Search movies...",
                  hintStyle: TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              )
            : Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Color.fromARGB(255, 105, 105, 105),
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    " $userName",
                    style: const TextStyle(fontSize: 20, color: Colors.white),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                _searchController.clear();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Wrapper()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --------- BANNER ---------
            if (randomPosterMovie != null)
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailsScreen(movie: randomPosterMovie!),
                    ),
                  ).then((_) => fetchUserNameAndMovies());
                },
                child: SizedBox(
                  height: 260,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Blurred background
                      Image.network(
                        randomPosterMovie!['image'],
                        width: double.infinity,
                        height: 260,
                        fit: BoxFit.cover,
                      ),
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                          child: Container(
                            color: Colors.black.withOpacity(
                              0.4,
                            ), // optional dark overlay
                          ),
                        ),
                      ),

                      // Centered poster
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            randomPosterMovie!['image'],
                            height: 220, // keep poster in correct ratio
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),

                      // Title at the bottom
                      Positioned(
                        bottom: 0,
                        left: 20,
                        right: 20,
                        child: Text(
                          randomPosterMovie!['title'],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                blurRadius: 8,
                                color: Colors.black,
                                offset: Offset(2, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // --------- RECOMMENDED ---------
            if (recommendedMovies.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  "Recommended for You",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 220,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: recommendedMovies.length,
                  itemBuilder: (_, index) {
                    final movie = recommendedMovies[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailsScreen(movie: movie),
                          ),
                        ).then((_) => fetchUserNameAndMovies());
                      },
                      child: Container(
                        width: 140,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                movie['image'],
                                height: 180,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              movie['title'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 16),

            // --------- GENRE FILTER ---------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonFormField<String>(
                value: selectedGenre,
                dropdownColor: Colors.grey[900],
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Filter by Genre",
                  labelStyle: TextStyle(color: Colors.white),
                ),
                items: getAllGenres()
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedGenre = value!);
                },
              ),
            ),

            const SizedBox(height: 10),

            // --------- MOVIES LIST ---------
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredMovies.length,
              itemBuilder: (_, index) {
                final movie = filteredMovies[index];
                final rating = userRatings[movie['id']] ?? 0;

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailsScreen(movie: movie),
                      ),
                    ).then((_) => fetchUserNameAndMovies());
                  },
                  child: Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Image.network(
                          movie['image'],
                          width: 100,
                          height: 150,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                movie['title'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                movie['genres'].join(', '),
                                style: const TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                movie['description'],
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: List.generate(5, (i) {
                                  return GestureDetector(
                                    onTap: () =>
                                        updateRating(movie['id'], i + 1),
                                    child: Icon(
                                      i < rating
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.yellow,
                                      size: 18,
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
