import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studytimer/data/app_data.dart';
import 'package:studytimer/state/app_controller.dart';
import 'package:studytimer_core/studytimer_core.dart';

import 'app_test.dart' show Harness, math;

void main() {
  testWidgets('a record added by hand is saved', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app(AppData(subjects: [math])));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    );
    container
        .read(appProvider.notifier)
        .addSession(
          Session(
            id: 'manual',
            subjectId: math.id,
            start: harness.now.subtract(const Duration(hours: 1)),
            end: harness.now,
          ),
        );
    await container.read(appProvider.notifier).saved;

    expect(harness.storage.text, contains('"manual"'));
  });
}
