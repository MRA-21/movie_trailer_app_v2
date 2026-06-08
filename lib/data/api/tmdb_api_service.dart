import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/movie_model.dart';

class TmdbApiException implements Exception {
  final String message;
  final int? statusCode;

  const TmdbApiException(this.message, {this.statusCode});

  @override
  String toString() => 'TmdbApiException: $message';
}

class TmdbApiService {
  static const String _baseUrl = 'https://api.themoviedb.org/3';

  final http.Client _client;

  TmdbApiService({http.Client? client}) : _client = client ?? http.Client();

  String get _authToken {
    final token = dotenv.env['TMDB_TOKEN'];
    if (token == null || token.isEmpty) {
      throw const TmdbApiException(
        'TMDB_TOKEN is missing. Add it to your .env file.',
      );
    }
    return token;
  }

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_authToken',
        'accept': 'application/json',
        'Content-Type': 'application/json',
      };

  Future<List<MovieModel>> getNowPlaying() async {
    final data = await _get('/movie/now_playing');
    return _parseMovieList(data);
  }

  Future<List<MovieModel>> getTrending() async {
    final data = await _get('/trending/movie/week');
    return _parseMovieList(data);
  }

  Future<List<MovieModel>> getTopRated() async {
    final data = await _get('/movie/top_rated');
    return _parseMovieList(data);
  }

  Future<List<MovieModel>> searchMovies(String query) async {
    if (query.trim().isEmpty) return [];
    final data = await _get(
      '/search/movie',
      queryParams: {'query': query.trim(), 'include_adult': 'false'},
    );
    return _parseMovieList(data);
  }

  Future<MovieDetailBundle> getMovieDetails(int movieId) async {
    final results = await Future.wait([
      _get('/movie/$movieId'),
      _get('/movie/$movieId/credits'),
      _get('/movie/$movieId/videos'),
    ]);

    final movieJson = results[0];
    final creditsJson = results[1];
    final videosJson = results[2];

    final movie = MovieModel.fromJson(movieJson);
    final cast = (creditsJson['cast'] as List<dynamic>? ?? [])
        .take(15)
        .map((e) => CastMember.fromJson(e as Map<String, dynamic>))
        .toList();

    final videos = (videosJson['results'] as List<dynamic>? ?? [])
        .map((e) => VideoModel.fromJson(e as Map<String, dynamic>))
        .toList();

    VideoModel? trailer;
    for (final video in videos) {
      if (video.isYouTubeTrailer) {
        trailer = video;
        break;
      }
    }
    if (trailer == null) {
      for (final video in videos) {
        if (video.site.toLowerCase() == 'youtube') {
          trailer = video;
          break;
        }
      }
    }

    return MovieDetailBundle(movie: movie, cast: cast, trailer: trailer);
  }

  List<MovieModel> _parseMovieList(Map<String, dynamic> data) {
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .map((e) => MovieModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: {
        'language': 'en-US',
        ...?queryParams,
      },
    );

    final response = await _client.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw TmdbApiException(
      'Request failed for $path',
      statusCode: response.statusCode,
    );
  }

  void dispose() {
    _client.close();
  }
}
