import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/app.dart';
import 'package:kiroween/data/local_store.dart';
import 'package:kiroween/domain/models.dart';
import 'package:kiroween/domain/progress.dart';
import 'package:kiroween/domain/solver.dart';
import 'package:kiroween/l10n/gen/app_localizations.dart';
import 'package:kiroween/state/providers.dart';
import 'package:kiroween/ui/level_screen.dart';

import 'data_test.dart' show FakeRemote, Mode;

LevelDef levelFile(int n) => LevelDef.fromJson(
    jsonDecode(File('assets/levels/level$n.json').readAsStringSync()) as Map<String, dynamic>);

Widget host(Widget child, {required ProviderContainer container, Locale locale = const Locale('en')}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );

ProviderContainer makeContainer({Mode mode = Mode.error}) => ProviderContainer(overrides: [
      localStoreProvider.overrideWithValue(LocalStore(MemoryKeyValue())),
      remoteProvider.overrideWithValue(FakeRemote(mode: mode)),
    ]);

Future<void> setSize(WidgetTester t, double w, double h) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('title page switches language without reload', (t) async {
    await setSize(t, 1280, 900);
    final c = makeContainer();
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const KiroweenApp()));
    // The debug stage gallery animates Stage 7 forever, so pump, not settle.
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Begin'), findsOneWidget);
    await t.tap(find.text('中文'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('开始'), findsOneWidget);
    expect(c.read(localStoreProvider).loadLocale(), 'zh');
  });

  testWidgets('level 1: rejected edit shows message, edits update goal, undo restores', (t) async {
    await setSize(t, 1400, 1000);
    final c = makeContainer();
    final level = levelFile(1);
    await t.pumpWidget(host(LevelPlay(level: level), container: c));
    await t.pump();
    final state = t.state<LevelPlayState>(find.byType(LevelPlay));
    expect(find.text('Goal blocked'), findsOneWidget);

    state.applyEdit(const RuleEdit(RuleOpKind.toggle, 'l1_draw'));
    await t.pump();
    expect(find.text('WARD has sealed this rule. It cannot be rewritten.'), findsOneWidget);

    state.applyEdit(const RuleEdit(RuleOpKind.setThreshold, 'l1_credential_gate', 6));
    await t.pump();
    expect(state.session.history, hasLength(1));
    state.applyEdit(const RuleEdit(RuleOpKind.toggle, 'l1_unlicensed_ban'));
    await t.pump();
    expect(find.text('Goal reached'), findsOneWidget);
    expect(c.read(progressProvider).isCompleted(1), isTrue);
    expect(c.read(progressProvider).stage, 1);
    expect(find.text('ZONE FREED!'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('tapping op buttons plays level 1 via the UI', (t) async {
    await setSize(t, 1400, 1000);
    final c = makeContainer();
    await t.pumpWidget(host(LevelPlay(level: levelFile(1)), container: c));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('card-l1_credential_gate')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('op-setThreshold-l1_credential_gate-6')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('card-l1_unlicensed_ban')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('op-toggle-l1_unlicensed_ban-null')));
    await t.pump();
    expect(find.text('Goal reached'), findsOneWidget);
    final state = t.state<LevelPlayState>(find.byType(LevelPlay));
    expect(state.session.completed, isTrue);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('offline: every WARD call fails, levels 1-7 complete via solver paths', (t) async {
    await setSize(t, 1400, 1000);
    final c = makeContainer(mode: Mode.error);
    for (var n = 1; n <= 7; n++) {
      expect(c.read(progressProvider).isUnlocked(n), isTrue);
      final level = levelFile(n);
      await t.pumpWidget(host(LevelPlay(key: ValueKey(n), level: level), container: c));
      await t.pump();
      final state = t.state<LevelPlayState>(find.byType(LevelPlay));
      for (final e in solve(level).path) {
        state.applyEdit(e);
        await t.pump();
      }
      expect(state.session.completed, isTrue, reason: 'level $n');
      expect(state.wardLine, isNotNull);
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(c.read(progressProvider).stage, maxStage);
    expect(c.read(progressProvider).completed.length, 7);
  });

  for (final width in [360.0, 1920.0]) {
    testWidgets('level 7 renders without overflow at width $width (zh)', (t) async {
      await setSize(t, width, 900);
      final c = makeContainer();
      await t.pumpWidget(host(LevelPlay(level: levelFile(7)), container: c, locale: const Locale('zh')));
      await t.pump();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('hint highlights the first solver step', (t) async {
    await setSize(t, 1400, 1000);
    final c = makeContainer();
    final level = levelFile(6);
    await t.pumpWidget(host(LevelPlay(level: level), container: c));
    await t.pump();
    await t.tap(find.text('Hint'));
    await t.pump();
    final state = t.state<LevelPlayState>(find.byType(LevelPlay));
    expect(state.hint, solve(level).path.first);
    expect(state.selectedId, state.hint!.ruleId);
  });
}
