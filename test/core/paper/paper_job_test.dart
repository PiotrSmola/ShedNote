// Unit test for the paper job guard: a second job started while one is running is ignored, and the guard
// is free again after a job fails.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/paper/paper_job.dart';

void main() {
  test('runs one job at a time and frees up after a failure', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final jobs = container.read(paperJobProvider.notifier);
    final gate = Completer<void>();
    var started = 0;

    final first = jobs.run(() {
      started++;
      return gate.future;
    });
    await jobs.run(() async => started++);
    expect(started, 1);
    expect(container.read(paperJobProvider), isTrue);
    gate.complete();
    await first;
    expect(container.read(paperJobProvider), isFalse);

    await expectLater(jobs.run(() async => throw StateError('printer gone')), throwsStateError);
    await jobs.run(() async => started++);
    expect(started, 2);
  });
}
