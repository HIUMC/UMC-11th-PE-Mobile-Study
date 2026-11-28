import 'package:dio/dio.dart'; // DioException 사용 가능
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../data/models/tmdb_genre_dto.dart';
import '../data/services/tmdb_movie_service.dart';

class MovieListViewModel extends ChangeNotifier { // 영화 목록 화면의 장르 Chip 상태. 영화 page는 PagedMoviesViewModel이 맡음
  MovieListViewModel(this._service); // 공용 Service를 밖에서 받음
  final TmdbMovieService _service;

  List<TmdbGenreDto> genres = const []; // 장르 Chip 목록. Genre API가 준 id와 name
  int? selectedGenreId; // 지금 고른 장르. null이면 전체
  bool _disposed = false; // 화면이 사라져 정리됐는지. 정리된 뒤 온 응답은 무시

  Future<void> loadGenres() async { // 처음 한 번. 실패해도 전체 Chip은 남아서 목록은 볼 수 있음
    try {
      final result = await _service.fetchGenres();
      if (_disposed) return;
      genres = result;
      notifyListeners();
    } on DioException {
      // 장르 목록이 없어도 전체 목록은 동작해서 따로 오류 화면을 띄우지 않음
    }
  }

  void selectGenre(int? genreId) { // Chip 선택 표시만 바꿈. 목록 요청은 화면이 PagedMoviesViewModel에 맡김
    selectedGenreId = genreId;
    notifyListeners();
  }

  @override
  void dispose() { // ChangeNotifierProvider가 화면이 사라질 때 불러줌
    _disposed = true;
    super.dispose();
  }
}
