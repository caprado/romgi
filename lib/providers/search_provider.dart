import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/rom_database_service.dart';
import 'api_provider.dart';

class SearchState {
  final String query;
  final List<String> selectedPlatforms;
  final List<String> selectedRegions;
  final bool retroAchievementsOnly;
  final SearchResult? result;
  final bool isLoading;
  final dynamic error;

  const SearchState({
    this.query = '',
    this.selectedPlatforms = const [],
    this.selectedRegions = const [],
    this.retroAchievementsOnly = false,
    this.result,
    this.isLoading = false,
    this.error,
  });

  SearchState copyWith({
    String? query,
    List<String>? selectedPlatforms,
    List<String>? selectedRegions,
    bool? retroAchievementsOnly,
    SearchResult? result,
    bool? isLoading,
    dynamic error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      selectedPlatforms: selectedPlatforms ?? this.selectedPlatforms,
      selectedRegions: selectedRegions ?? this.selectedRegions,
      retroAchievementsOnly:
          retroAchievementsOnly ?? this.retroAchievementsOnly,
      result: result ?? this.result,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  final RomDatabaseService _db;

  static const _raOnlyKey = 'search_ra_only';

  SearchNotifier(this._db) : super(const SearchState()) {
    _loadRaOnly();
  }

  Future<void> _loadRaOnly() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted && (prefs.getBool(_raOnlyKey) ?? false)) {
      state = state.copyWith(retroAchievementsOnly: true);
    }
  }

  Future<void> search({String? query}) async {
    state = state.copyWith(
      query: query ?? state.query,
      isLoading: true,
      clearError: true,
    );

    try {
      final result = await _db.search(
        query: state.query.isEmpty ? null : state.query,
        platforms: state.selectedPlatforms.isEmpty
            ? null
            : state.selectedPlatforms,
        regions: state.selectedRegions.isEmpty ? null : state.selectedRegions,
        retroAchievementsOnly: state.retroAchievementsOnly,
        page: 1,
      );

      state = state.copyWith(result: result, isLoading: false);
    } catch (error) {
      state = state.copyWith(error: error, isLoading: false);
    }
  }

  Future<void> loadNextPage() async {
    final currentResult = state.result;
    if (currentResult == null || !currentResult.hasMore || state.isLoading) {
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final nextPage = currentResult.currentPage + 1;
      final result = await _db.search(
        query: state.query.isEmpty ? null : state.query,
        platforms: state.selectedPlatforms.isEmpty
            ? null
            : state.selectedPlatforms,
        regions: state.selectedRegions.isEmpty ? null : state.selectedRegions,
        retroAchievementsOnly: state.retroAchievementsOnly,
        page: nextPage,
      );

      // Append new entries to existing ones
      final combinedEntries = [...currentResult.entries, ...result.entries];
      final combinedResult = SearchResult(
        entries: combinedEntries,
        totalResults: result.totalResults,
        currentPage: result.currentPage,
        totalPages: result.totalPages,
        currentResults: combinedEntries.length,
      );

      state = state.copyWith(result: combinedResult, isLoading: false);
    } catch (error) {
      state = state.copyWith(error: error, isLoading: false);
    }
  }

  void setSelectedPlatforms(List<String> platforms) {
    state = state.copyWith(selectedPlatforms: platforms);
  }

  void setSelectedRegions(List<String> regions) {
    state = state.copyWith(selectedRegions: regions);
  }

  void setRetroAchievementsOnly(bool value) {
    state = state.copyWith(retroAchievementsOnly: value);
    SharedPreferences.getInstance().then((p) => p.setBool(_raOnlyKey, value));
  }

  void clearFilters() {
    state = state.copyWith(selectedPlatforms: [], selectedRegions: []);
    setRetroAchievementsOnly(false);
  }

  void reset() {
    state = SearchState(
      selectedPlatforms: state.selectedPlatforms,
      selectedRegions: state.selectedRegions,
      retroAchievementsOnly: state.retroAchievementsOnly,
    );
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((
  ref,
) {
  final db = ref.watch(romDatabaseProvider);

  return SearchNotifier(db);
});
