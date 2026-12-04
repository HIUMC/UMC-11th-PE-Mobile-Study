import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/utils/map_bounded.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/load_phase.dart';

import '../support/fake_server.dart';

const _account = 'a@a.com';

void main() {
  late FakeServer server;
  late SessionGuard guard;
  late FavoriteApiService favoriteApi;

  setUp(() {
    server = FakeServer()..favorites[_account] = [];
    guard = SessionGuard()..startSession(_account);
    favoriteApi = FavoriteApiService(
      Dio(
        BaseOptions(
          baseUrl: 'https://workbook.devnoco.com',
          headers: {'Authorization': 'Bearer token-$_account'},
        ),
      )..httpClientAdapter = server,
    );
  });

  group('FavoriteDetailViewModel', () {
    late FavoriteDetailViewModel vm;

    setUp(() {
      vm = FavoriteDetailViewModel(
        movieId: 550,
        favoriteApi: favoriteApi,
        sessionGuard: guard,
        accountId: _account,
      );
    });

    test('서버 성공 뒤에 등록·해제 상태를 바꾼다', () async {
      await vm.load();
      expect(vm.isFavorite, isFalse);

      final saving = vm.toggle();
      expect(vm.isSaving, isTrue);
      expect(vm.isFavorite, isFalse, reason: '응답 전에는 바꾸지 않습니다.');
      expect(await vm.toggle(), isFalse, reason: '요청 중 중복 탭은 무시합니다.');
      expect(await saving, isTrue);
      expect(vm.isFavorite, isTrue);

      await vm.toggle();
      expect(vm.isFavorite, isFalse);
      expect(vm.isSaving, isFalse);
      expect(server.favorites[_account], isEmpty);
    });

    test('이미 등록(409)이면 POST를 반복하지 않고 GET으로 맞춘다', () async {
      await vm.load();
      server.favorites[_account]!.add(550);

      await vm.toggle();

      expect(vm.isFavorite, isTrue);
      expect(vm.errorMessage, isNull);
      expect(server.countOf('POST', '/v8/favorites'), 1);
      expect(server.countOf('GET', '/v8/favorites/550'), 2);
    });

    test('이미 해제(404)면 GET으로 맞추고, 회원 없음 404와 구분한다', () async {
      server.favorites[_account]!.add(550);
      await vm.load();
      server.favorites[_account]!.clear();
      await vm.toggle();
      expect(vm.isFavorite, isFalse);
      expect(vm.errorMessage, isNull);

      final checks = server.countOf('GET', '/v8/favorites/550');
      server.intercept = (_) => FakeServer.error(404, 'MEMBER404_1');
      await vm.toggle();
      expect(vm.errorMessage, contains('회원'));
      expect(server.countOf('GET', '/v8/favorites/550'), checks);
    });

    test('실패하면 이전 상태를 유지한다', () async {
      await vm.load();
      server.intercept = (_) => FakeServer.error(500, 'COMMON500');

      expect(await vm.toggle(), isTrue);

      expect(vm.isFavorite, isFalse);
      expect(vm.errorMessage, '즐겨찾기 등록에 실패했습니다.');
      expect(vm.isSaving, isFalse);
    });

    test('요청 중 세션이 바뀌거나 dispose되면 결과를 반영하지 않는다', () async {
      await vm.load();
      final saving = vm.toggle();
      guard.startSession('b@b.com');
      expect(await saving, isFalse);
      expect(vm.isFavorite, isFalse);

      guard.startSession(_account);
      final disposed = FavoriteDetailViewModel(
        movieId: 550,
        favoriteApi: favoriteApi,
        sessionGuard: guard,
        accountId: _account,
      );
      final loading = disposed.load();
      disposed.dispose();
      await loading;
      expect(disposed.hasLoadedStatus, isFalse);
    });
  });

  group('FavoritesViewModel', () {
    late FavoritesViewModel vm;

    setUp(() {
      vm = FavoritesViewModel(
        favoriteApi: favoriteApi,
        tmdbApi: TmdbMovieService(
          Dio(BaseOptions(baseUrl: 'https://api.themoviedb.org/3'))
            ..httpClientAdapter = server,
        ),
        sessionGuard: guard,
        accountId: _account,
      );
    });

    test('빈 목록과 조회 오류를 구분한다', () async {
      await vm.refresh();
      expect(vm.phase, LoadPhase.empty);

      server.intercept = (_) => FakeServer.error(500, 'COMMON500');
      await vm.refresh();
      expect(vm.phase, LoadPhase.error);
    });

    test('한 건이 실패해도 목록을 보여주고 그 카드만 다시 조회한다', () async {
      server.favorites[_account] = [1, 2];
      server.brokenMovieIds.add(2);

      await vm.refresh();
      expect(vm.phase, LoadPhase.ready);
      expect(vm.items.map((item) => item.hasMovie), [true, false]);
      expect(vm.items.first.movie!.toMovie().genre, '액션');

      server.brokenMovieIds.clear();
      server.requests.clear();
      await vm.retryMovie(vm.items.last.favorite);

      expect(vm.items.map((item) => item.hasMovie), [true, true]);
      expect(server.requests.map((r) => r.uri.path), ['/3/movie/2']);
    });

    test('조회 중 계정이 바뀌면 이전 계정의 목록을 반영하지 않는다', () async {
      server.favorites[_account] = [1];
      final loading = vm.refresh();
      guard.startSession('b@b.com');
      await loading;

      expect(vm.items, isEmpty);
    });
  });

  test('mapBounded는 동시 실행 수를 지키고 입력 순서대로 돌려준다', () async {
    var running = 0;
    var maxRunning = 0;

    final result = await mapBounded(List.generate(20, (i) => i), 5, (i) async {
      running++;
      if (running > maxRunning) maxRunning = running;
      await Future<void>.delayed(Duration(milliseconds: 20 - i));
      running--;
      return i * 2;
    });

    expect(maxRunning, 5);
    expect(result, List.generate(20, (i) => i * 2));
  });
}
