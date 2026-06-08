import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/tmdb_api_service.dart';
import '../data/models/movie_model.dart';

enum LoadingState { idle, loading, success, error }

class MovieProvider extends ChangeNotifier {
  static const String _favoritesKey = 'favorite_movies';

  final TmdbApiService _apiService;

  LoadingState _homeState = LoadingState.idle;
  LoadingState _searchState = LoadingState.idle;
  LoadingState _detailState = LoadingState.idle;

  String? _homeError;
  String? _searchError;
  String? _detailError;

  List<MovieModel> _nowPlaying = [];
  List<MovieModel> _trending = [];
  List<MovieModel> _topRated = [];
  List<MovieModel> _searchResults = [];
  List<MovieModel> _favorites = [];

  MovieDetailBundle? _selectedDetail;
  String _searchQuery = '';

  MovieProvider({TmdbApiService? apiService})
      : _apiService = apiService ?? TmdbApiService();

  LoadingState get homeState => _homeState;
  LoadingState get searchState => _searchState;
  LoadingState get detailState => _detailState;

  String? get homeError => _homeError;
  String? get searchError => _searchError;
  String? get detailError => _detailError;

  List<MovieModel> get nowPlaying => _nowPlaying;
  List<MovieModel> get trending => _trending;
  List<MovieModel> get topRated => _topRated;
  List<MovieModel> get searchResults => _searchResults;
  List<MovieModel> get favorites => _favorites;
  MovieDetailBundle? get selectedDetail => _selectedDetail;
  String get searchQuery => _searchQuery;

  bool isFavorite(int movieId) =>
      _favorites.any((movie) => movie.id == movieId);

  Future<void> loadHomeData() async {
    _homeState = LoadingState.loading;
    _homeError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.getNowPlaying(),
        _apiService.getTrending(),
        _apiService.getTopRated(),
      ]);

      _nowPlaying = results[0];
      _trending = results[1];
      _topRated = results[2];
      _homeState = LoadingState.success;
    } on TmdbApiException catch (e) {
      _homeError = e.message;
      _homeState = LoadingState.error;
    } catch (e) {
      _homeError = 'Failed to load movies. Please try again.';
      _homeState = LoadingState.error;
    }

    notifyListeners();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_favoritesKey) ?? [];

    _favorites = raw
        .map((entry) {
          try {
            return MovieModel.fromStorageJson(
              json.decode(entry) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<MovieModel>()
        .toList();

    notifyListeners();
  }

  Future<void> toggleFavorite(MovieModel movie) async {
    if (isFavorite(movie.id)) {
      _favorites.removeWhere((m) => m.id == movie.id);
    } else {
      _favorites.insert(0, movie);
    }

    await _persistFavorites();
    notifyListeners();
  }

  Future<void> _persistFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        _favorites.map((movie) => json.encode(movie.toJson())).toList();
    await prefs.setStringList(_favoritesKey, encoded);
  }

  Future<void> searchMovies(String query) async {
    _searchQuery = query;

    if (query.trim().isEmpty) {
      _searchResults = [];
      _searchState = LoadingState.idle;
      _searchError = null;
      notifyListeners();
      return;
    }

    _searchState = LoadingState.loading;
    _searchError = null;
    notifyListeners();

    try {
      _searchResults = await _apiService.searchMovies(query);
      _searchState = LoadingState.success;
    } on TmdbApiException catch (e) {
      _searchError = e.message;
      _searchState = LoadingState.error;
    } catch (e) {
      _searchError = 'Search failed. Check your connection.';
      _searchState = LoadingState.error;
    }

    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    _searchState = LoadingState.idle;
    _searchError = null;
    notifyListeners();
  }

  Future<void> loadMovieDetails(int movieId) async {
    _detailState = LoadingState.loading;
    _detailError = null;
    _selectedDetail = null;
    notifyListeners();

    try {
      _selectedDetail = await _apiService.getMovieDetails(movieId);
      _detailState = LoadingState.success;
    } on TmdbApiException catch (e) {
      _detailError = e.message;
      _detailState = LoadingState.error;
    } catch (e) {
      _detailError = 'Failed to load movie details.';
      _detailState = LoadingState.error;
    }

    notifyListeners();
  }

  void clearSelectedDetail() {
    _selectedDetail = null;
    _detailState = LoadingState.idle;
    _detailError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}
