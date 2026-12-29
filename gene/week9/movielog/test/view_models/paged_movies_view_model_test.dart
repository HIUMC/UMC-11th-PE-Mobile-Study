import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/tmdb/tmdb_dto.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';

import '../support/fake_server.dart';

typedef _Page = TmdbPage<TmdbMovieDto>;

/// 응답 시점을 테스트에서 직접 정하는 Service
class _ControlledService extends TmdbMovieService {
  _ControlledService() : super(Dio());

  final List<({String condition, int page, Completer<_Page> response})> calls =
      [];

  @override
  Future<List<TmdbGenreDto>> fetchGenres() async => const [];

  @override
  Future<_Page> discoverMovies({int? genreId, int page = 1}) =>
      _add('genre:$genreId', page);

  @override
  Future<_Page> searchMovies({required String query, int page = 1}) =>
      _add('query:$query', page);

  Future<_Page> _add(String condition, int page) {
    final response = Completer<_Page>();
    calls.add((condition: condition, page: page, response: response));
    return response.future;
  }

  void succeed(int index, List<int> ids, {int total = 3}) =>
      calls[index].response.complete(
        TmdbPage.fromJson(
          FakeServer.page(calls[index].page, total, ids),
          TmdbMovieDto.fromJson,
        ),
      );

  void fail(int index) =>
      calls[index].response.completeError(Exception('network'));
}

void main() {
  late _ControlledService service;
  late PagedMoviesViewModel vm;

  setUp(() {
    service = _ControlledService();
    vm = PagedMoviesViewModel(tmdbApi: service);
  });

  List<int> ids() => [for (final movie in vm.movies) movie.id];

  Future<void> loadFirstPage({int total = 3}) async {
    final loading = vm.loadInitial();
    service.succeed(0, [1, 2], total: total);
    await loading;
  }

  test('다음 page를 중복 없이 아래에 추가하고 중복 요청을 막는다', () async {
    await loadFirstPage();

    final more = vm.loadNextPage();
    vm.loadNextPage();
    expect(vm.isLoadingMore, isTrue);
    expect(ids(), [1, 2], reason: '추가 로딩 중에도 기존 목록을 유지합니다.');
    expect(service.calls, hasLength(2));

    service.succeed(1, [2, 3]);
    await more;
    expect(ids(), [1, 2, 3]);
    expect(vm.nextPage, 3);
  });

  test('추가 조회에 실패하면 목록을 유지하고 같은 page를 다시 요청한다', () async {
    await loadFirstPage();

    final more = vm.loadNextPage();
    service.fail(1);
    await more;
    expect(vm.loadMoreError, isNotNull);
    expect(vm.phase, LoadPhase.ready);
    expect(ids(), [1, 2]);

    final retry = vm.loadNextPage();
    service.succeed(2, [3]);
    await retry;
    expect(service.calls.map((call) => call.page), [1, 2, 2]);
    expect(vm.loadMoreError, isNull);
    expect(ids(), [1, 2, 3]);
  });

  test('마지막 page면 더 요청하지 않고, 500 page를 넘기지 않는다', () async {
    await loadFirstPage(total: 1);
    expect(vm.hasMore, isFalse);
    await vm.loadNextPage();
    expect(service.calls, hasLength(1));

    final reload = vm.loadInitial();
    service.succeed(1, [1], total: 40000);
    await reload;
    expect(vm.totalPages, 500);
    vm.nextPage = 501;
    await vm.loadNextPage();
    expect(service.calls, hasLength(2));
  });

  test('장르를 바꾸면 이전 장르의 늦은 응답·오류를 무시한다', () async {
    final old = vm.loadInitial(genreId: 1);
    final failed = vm.loadInitial(genreId: 2);
    final latest = vm.loadInitial(genreId: 3);

    service.succeed(2, [30]);
    await latest;
    service.succeed(0, [10]);
    service.fail(1);
    await Future.wait([old, failed]);

    expect(ids(), [30]);
    expect(vm.phase, LoadPhase.ready);
    expect(vm.errorMessage, isNull);
  });

  test('추가 로딩 중 검색어를 바꾸면 추가 로딩 상태까지 초기화한다', () async {
    final first = vm.loadInitial(query: ' 이전 ');
    service.succeed(0, [1]);
    await first;
    expect(service.calls.first.condition, 'query:이전');

    final more = vm.loadNextPage();
    final next = vm.loadInitial(query: '새 검색어');
    expect(vm.movies, isEmpty);
    expect(vm.isLoadingMore, isFalse);
    expect(vm.nextPage, 1);

    service.succeed(1, [2]);
    await more;
    expect(vm.movies, isEmpty);
    expect(vm.phase, LoadPhase.loading);

    service.succeed(2, [9]);
    await next;
    expect(ids(), [9]);
  });

  test('빈 결과와 첫 조회 오류를 구분하고, dispose 뒤 응답은 무시한다', () async {
    final empty = vm.loadInitial(query: 'a');
    service.succeed(0, [], total: 0);
    await empty;
    expect(vm.phase, LoadPhase.empty);

    final error = vm.loadInitial(query: 'a');
    service.fail(1);
    await error;
    expect(vm.phase, LoadPhase.error);

    final late = vm.loadInitial(query: 'a');
    vm.dispose();
    service.succeed(2, [1]);
    await late;
    expect(vm.movies, isEmpty);
  });
}
