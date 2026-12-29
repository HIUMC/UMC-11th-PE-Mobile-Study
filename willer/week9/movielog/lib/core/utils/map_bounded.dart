Future<List<R>> mapBounded<T, R>( // 값마다 비동기 변환을 하되 동시에 concurrency개까지만 실행. 결과는 입력 순서 그대로
  Iterable<T> values,
  int concurrency,
  Future<R> Function(T value) convert,
) async {
  final input = values.toList(growable: false);
  if (input.isEmpty) return <R>[];
  if (concurrency <= 0) {
    throw ArgumentError.value(concurrency, 'concurrency', 'must be positive');
  }
  final output = List<R?>.filled(input.length, null); // 끝난 순서와 상관없이 원래 자리에 넣으려고 칸을 미리 만듦
  var next = 0; // 다음에 처리할 칸 번호. 일꾼들이 같이 씀

  Future<void> worker() async { // 일꾼 하나. 하나 끝나면 다음 칸을 가져감
    while (true) {
      final index = next++;
      if (index >= input.length) return;
      output[index] = await convert(input[index]);
    }
  }

  final workers = List.generate(
    concurrency.clamp(1, input.length), // 입력이 3개면 일꾼도 3명이면 충분
    (_) => worker(),
  );
  await Future.wait(workers); // 일꾼이 전부 끝날 때까지 기다림
  return output.cast<R>();
}
