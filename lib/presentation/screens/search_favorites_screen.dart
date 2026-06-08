import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/movie_model.dart';
import '../../providers/movie_provider.dart';
import '../widgets/movie_poster_card.dart';
import 'detail_screen.dart';

class SearchFavoritesScreen extends StatefulWidget {
  const SearchFavoritesScreen({super.key});

  @override
  State<SearchFavoritesScreen> createState() => _SearchFavoritesScreenState();
}

class _SearchFavoritesScreenState extends State<SearchFavoritesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MovieProvider>().loadFavorites();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      context.read<MovieProvider>().searchMovies(value);
    });
  }

  void _openDetail(int movieId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(movieId: movieId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Search', icon: Icon(Icons.search_rounded)),
            Tab(text: 'Favorites', icon: Icon(Icons.bookmark_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SearchTab(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: () {
              _searchController.clear();
              context.read<MovieProvider>().clearSearch();
            },
            onTapMovie: _openDetail,
          ),
          _FavoritesTab(onTapMovie: _openDetail),
        ],
      ),
    );
  }
}

class _SearchTab extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<int> onTapMovie;

  const _SearchTab({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onTapMovie,
  });

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search movies...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: widget.controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: widget.onClear,
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: Consumer<MovieProvider>(
            builder: (context, provider, _) {
              if (provider.searchQuery.trim().isEmpty) {
                return const _EmptyState(
                  icon: Icons.movie_filter_outlined,
                  title: 'Find your next watch',
                  subtitle: 'Type a movie title to search TMDB live',
                );
              }

              if (provider.searchState == LoadingState.loading) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                );
              }

              if (provider.searchState == LoadingState.error) {
                return _EmptyState(
                  icon: Icons.error_outline,
                  title: 'Search failed',
                  subtitle: provider.searchError ?? 'Please try again',
                );
              }

              if (provider.searchResults.isEmpty) {
                return const _EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matches found',
                  subtitle: 'Try a different title or keyword',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: provider.searchResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final movie = provider.searchResults[index];
                  return _MovieListTile(
                    movie: movie,
                    onTap: () => widget.onTapMovie(movie.id),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  final ValueChanged<int> onTapMovie;

  const _FavoritesTab({required this.onTapMovie});

  @override
  Widget build(BuildContext context) {
    return Consumer<MovieProvider>(
      builder: (context, provider, _) {
        if (provider.favorites.isEmpty) {
          return const _EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: 'No favorites yet',
            subtitle: 'Bookmark movies from details to save them offline',
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.62,
          ),
          itemCount: provider.favorites.length,
          itemBuilder: (context, index) {
            final movie = provider.favorites[index];
            return MoviePosterCard(
              movie: movie,
              width: double.infinity,
              height: 200,
              onTap: () => onTapMovie(movie.id),
            );
          },
        );
      },
    );
  }
}

class _MovieListTile extends StatelessWidget {
  final MovieModel movie;
  final VoidCallback onTap;

  const _MovieListTile({required this.movie, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.panel,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 56,
                  height: 84,
                  child: movie.posterUrl.isNotEmpty
                      ? Image.network(
                          movie.posterUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: AppColors.background),
                        )
                      : Container(
                          color: AppColors.background,
                          child: const Icon(Icons.movie_outlined),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star,
                            size: 14, color: AppColors.accent),
                        const SizedBox(width: 4),
                        Text(movie.voteAverage.toStringAsFixed(1)),
                        if (movie.releaseDate.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Text(
                            movie.releaseDate.split('-').first,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.accent.withValues(alpha: 0.7)),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
