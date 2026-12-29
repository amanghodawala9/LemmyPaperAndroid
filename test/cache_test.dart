import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:lemmy_paper/services/cache_service.dart';

import 'support/harness.dart';

void main() {
  late Directory dir;
  late LazyBox<String> box;
  late CacheService cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lemmy_paper_test');
    box = await openTempBox(dir);
    cache = CacheService(box);
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('stores, reads and clears one account only', () async {
    await cache.write('ada@x', 'k', [1, 2]);
    await cache.write('bea@x', 'k', 'other');
    expect((await cache.read('ada@x', 'k'))!.value, [1, 2]);
    await cache.clearAccount('ada@x');
    expect(await cache.read('ada@x', 'k'), isNull);
    expect((await cache.read('bea@x', 'k'))!.value, 'other');
  });

  test('pruning drops the oldest entries', () async {
    for (var i = 0; i < 160; i++) {
      await box.put('a|$i', '{"t":$i,"v":$i}');
    }
    await cache.prune();
    expect(box.length, 150);
    expect(await cache.read('a', '9'), isNull);
    expect((await cache.read('a', '10'))!.value, 10);
  });

  test('damaged entries read as a miss', () async {
    await box.put('a|k', 'not json');
    expect(await cache.read('a', 'k'), isNull);
  });
}
