import 'package:flutter/foundation.dart';

import 'package:movielog/core/utils/safe_notify.dart';
import 'package:movielog/data/services/movie_list_preference.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/tmdb/tmdb_dto.dart';

/// 영화 목록 화면의 장르·정렬 선택만 관리합니다.
/// 영화 page 조회는 PagedMoviesViewModel이 담당합니다.
class MovieListViewModel extends ChangeNotifier with SafeNotify {
  MovieListViewModel(this._service, {MovieListPreference? preference})
    : _preference = preference ?? MovieListPreference();

  final TmdbMovieService _service;
  final MovieListPreference _preference;

  /// Chip으로 보여줄 장르. '전체'는 API에 없으므로 화면에서 앞에 붙입니다.
  List<TmdbGenreDto> genres = const [];

  /// null이면 '전체'
  int? selectedGenreId;
  MovieSortOrder sortOrder = MovieSortOrder.popularity;

  bool get isFiltered => selectedGenreId != null;

  /// 저장된 설정과 장르 목록을 불러옵니다.
  /// 장르 조회에 실패하면 [genres]가 비어 있고, 영화는 '전체'로 조회합니다.
  Future<void> load() async {
    try {
      final (savedGenre, savedSort) = await (
        _preference.readGenre(),
        _preference.readSortOrder(),
      ).wait;
      sortOrder = savedSort;

      genres = await _service.fetchGenres();
      // 저장된 장르가 현재 목록에 없으면 '전체'로 되돌립니다.
      final savedId = int.tryParse(savedGenre);
      selectedGenreId = genres.any((g) => g.id == savedId) ? savedId : null;
    } catch (error) {
      debugPrint('[장르 조회 실패] ${error.runtimeType}');
    }
    notifyIfAlive();
  }

  void selectGenre(int? genreId) {
    selectedGenreId = genreId;
    _preference.saveGenre(
      genreId == null ? MovieListPreference.allGenre : '$genreId',
    );
    notifyIfAlive();
  }

  /// 정렬은 이미 받은 목록에만 적용하므로 다시 요청하지 않습니다.
  void selectSortOrder(MovieSortOrder order) {
    sortOrder = order;
    _preference.saveSortOrder(order);
    notifyIfAlive();
  }
}
