import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../models/movie.dart';
import '../../repositories/rating_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/recommendation_service.dart';
import '../../services/tmdb_service.dart';
import '../details/details_screen.dart';
import '../trailer/trailer_screen.dart';
import 'widgets/genre_filter.dart';
import 'widgets/hero_banner.dart';
import 'widgets/movie_list_tile.dart';
import 'widgets/recommended_row.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final _ratings = RatingRepository(_uid);
  final _users = UserRepository();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  StreamSubscription<String>? _nameSubscription;

  /// Pages loaded up front (they also feed the recommender); more pages
  /// load one at a time as the user scrolls.
  static const int _initialPages = 5;
  static final List<String> _genres = [
    'All',
    ...(tmdbGenres.values.toList()..sort()),
  ];

  int _nextPage = _initialPages + 1;
  int _totalPages = _initialPages;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;
  bool get _hasMore => _nextPage <= _totalPages;

  List<Movie> _movies = [];
  List<Movie> _recommended = [];
  Map<String, int> _userRatings = {};
  Movie? _bannerMovie;
  String _userName = '';

  bool _loading = true;
  String? _error;
  bool _searching = false;
  String _selectedGenre = 'All';

  /// Increases with every recommendation request, so a slow older
  /// response can't overwrite a newer one.
  int _recommendationRequest = 0;

  @override
  void initState() {
    super.initState();
    // Listen instead of reading once: right after signup the name is
    // written a moment after this screen appears.
    _nameSubscription = _users.watchName(_uid).listen((name) {
      if (mounted) setState(() => _userName = name);
    });
    _scrollController.addListener(_onScroll);
    _loadAll();
  }

  @override
  void dispose() {
    _nameSubscription?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Start loading the next page when the user is near the bottom.
  void _onScroll() {
    if (_scrollController.position.extentAfter < 800) _loadMore();
  }

  // ---------- Data ----------

  /// Loads movies, ratings and recommendations. [showSpinner] is false for
  /// pull-to-refresh, which shows its own indicator.
  Future<void> _loadAll({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      // Ratings are optional: if Firebase fails, still show the movies.
      final ratingsFuture = _ratings.fetchAll().then<Map<String, int>?>(
        (r) => r,
        onError: (Object e) {
          debugPrint('Ratings error: $e');
          _showMessage('Could not load your ratings: ${_describe(e)}');
          return null;
        },
      );
      final firstPages = await TmdbService.fetchPopularPages(_initialPages);
      final movies = firstPages.movies;
      final ratings = await ratingsFuture ?? _userRatings;
      final recommended = await _recommendationsFor(ratings, movies);
      if (!mounted) return;
      setState(() {
        _movies = movies;
        _totalPages = firstPages.totalPages;
        _nextPage = _initialPages + 1;
        _loadMoreFailed = false;
        _userRatings = ratings;
        _recommended = recommended;
        _bannerMovie = _pickFeatured(movies);
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Load error: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load movies: ${_describe(e)}';
      });
    }
  }

  /// A random movie for the hero, preferring ones with both artworks.
  Movie? _pickFeatured(List<Movie> movies) {
    final withArt = movies
        .where((m) => m.hasImage && m.backdropUrl.isNotEmpty)
        .toList();
    final pool = withArt.isNotEmpty ? withArt : movies;
    return pool.isEmpty ? null : pool[Random().nextInt(pool.length)];
  }

  /// Appends the next TMDB page to the list (infinite scroll).
  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _loadMoreFailed = false;
    });
    try {
      final page = await TmdbService.fetchPopularPage(_nextPage);
      if (!mounted) return;
      final known = {for (final m in _movies) m.id};
      setState(() {
        _movies = [
          ..._movies,
          for (final m in page.movies)
            if (known.add(m.id)) m,
        ];
        _totalPages = page.totalPages;
        _nextPage++;
        _loadingMore = false;
      });
    } catch (e) {
      debugPrint('Load more error: $e');
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _loadMoreFailed = true;
      });
    }
  }

  /// Short, readable reason for an error (Firebase errors carry a code).
  String _describe(Object e) {
    if (e is FirebaseException) {
      return e.code == 'permission-denied'
          ? 'permission denied by the Firebase database rules'
          : (e.message ?? e.code);
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Recommendations from the ML API, or the most popular movies if the
  /// user has no ratings yet or the API is unreachable.
  Future<List<Movie>> _recommendationsFor(
    Map<String, int> ratings,
    List<Movie> movies,
  ) async {
    final fallback = movies.take(10).toList();
    if (ratings.isEmpty) return fallback;
    try {
      final recommended = await RecommendationService.fetchRecommendations(
        ratings,
        movies,
      );
      return recommended.isEmpty ? fallback : recommended;
    } catch (e) {
      debugPrint('ML API error: $e');
      return fallback;
    }
  }

  Future<void> _refreshRecommendations() async {
    final request = ++_recommendationRequest;
    final recommended = await _recommendationsFor(
      Map.of(_userRatings),
      _movies,
    );
    if (!mounted || request != _recommendationRequest) return;
    setState(() => _recommended = recommended);
  }

  Future<void> _rate(String movieId, int rating) async {
    final previous = _userRatings[movieId];
    setState(() => _userRatings[movieId] = rating); // show it immediately
    try {
      await _ratings.setRating(movieId, rating);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (previous == null) {
          _userRatings.remove(movieId);
        } else {
          _userRatings[movieId] = previous;
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save rating')));
      return;
    }
    await _refreshRecommendations();
  }

  /// Opens the details screen. Only ratings can change there, so on return
  /// we reload just the ratings: no spinner, same banner, same scroll.
  Future<void> _openDetails(Movie movie) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailsScreen(movie: movie)),
    );
    try {
      final ratings = await _ratings.fetchAll();
      if (!mounted || mapEquals(ratings, _userRatings)) return;
      setState(() => _userRatings = ratings);
      await _refreshRecommendations();
    } catch (e) {
      debugPrint('Could not refresh ratings: $e');
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    if (_error != null && _movies.isEmpty) {
      return _ErrorView(message: _error!, onRetry: _loadAll);
    }

    // A fixed list of all TMDB genres, so it never changes as pages load.
    final genre = _selectedGenre;
    final query = _searchController.text.toLowerCase();
    final filtered = [
      for (final m in _movies)
        if ((genre == 'All' || m.genres.contains(genre)) &&
            m.title.toLowerCase().contains(query))
          m,
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: () => _loadAll(showSpinner: false),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            if (_bannerMovie case final banner?)
              SliverToBoxAdapter(
                child: HeroBanner(
                  movie: banner,
                  onPlay: () => openTrailer(context, banner),
                  onInfo: () => _openDetails(banner),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            if (_recommended.isNotEmpty)
              SliverToBoxAdapter(
                child: RecommendedRow(
                  movies: _recommended,
                  onTap: _openDetails,
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                child: GenreFilter(
                  genres: _genres,
                  selected: genre,
                  onChanged: (g) => setState(() => _selectedGenre = g),
                ),
              ),
            ),
            SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (_, index) {
                final movie = filtered[index];
                return MovieListTile(
                  movie: movie,
                  rating: _userRatings[movie.id] ?? 0,
                  onTap: () => _openDetails(movie),
                  onRate: (rating) => _rate(movie.id, rating),
                );
              },
            ),
            SliverToBoxAdapter(child: _buildListFooter()),
          ],
        ),
      ),
    );
  }

  /// Bottom of the infinite list: spinner while loading, retry on error,
  /// a manual button when a filter leaves too few rows to scroll.
  Widget _buildListFooter() {
    final Widget child;
    if (_loadingMore) {
      child = const CircularProgressIndicator(color: Colors.white);
    } else if (_loadMoreFailed) {
      child = TextButton.icon(
        onPressed: _loadMore,
        icon: const Icon(Icons.refresh),
        label: const Text('Could not load more. Tap to retry'),
      );
    } else if (_hasMore) {
      child = TextButton(
        onPressed: _loadMore,
        child: const Text('Load more movies'),
      );
    } else {
      child = const Text(
        "You've reached the end",
        style: TextStyle(color: Colors.white54),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(child: child),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: _searching
          ? TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Search movies...',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onChanged: (_) => setState(() {}),
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: const Color(0xFF696969),
                  child: Text(
                    _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _userName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 20, color: Colors.white),
                  ),
                ),
              ],
            ),
      actions: [
        IconButton(
          icon: Icon(_searching ? Icons.close : Icons.search),
          onPressed: () => setState(() {
            _searching = !_searching;
            _searchController.clear();
          }),
        ),
        IconButton(
          icon: const Icon(Icons.logout),
          // Wrapper listens to auth state and shows LoginScreen.
          onPressed: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, color: Colors.white54, size: 48),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
