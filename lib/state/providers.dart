import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_store.dart';
import '../data/progress_repository.dart';
import '../data/remote.dart';
import '../data/ward_service.dart';
import '../domain/models.dart';
import '../domain/progress.dart';

/// Overridden in main() and in tests.
final localStoreProvider = Provider<LocalStore>((ref) => LocalStore(MemoryKeyValue()));
final remoteProvider = Provider<Remote>((ref) => const OfflineRemote());

final repositoryProvider = Provider<ProgressRepository>(
    (ref) => ProgressRepository(ref.watch(localStoreProvider), ref.watch(remoteProvider)));

final wardServiceProvider = Provider<WardService>((ref) => WardService(ref.watch(remoteProvider)));

/// Chooses the start locale: saved preference, else browser language, else en.
String initialLocale(String? saved, String? platformLanguage) {
  if (saved == 'en' || saved == 'zh') return saved!;
  if (platformLanguage != null && platformLanguage.toLowerCase().startsWith('zh')) return 'zh';
  return 'en';
}

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final store = ref.watch(localStoreProvider);
    final platform = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return Locale(initialLocale(store.loadLocale(), platform));
  }

  void set(String code) {
    if (code != 'en' && code != 'zh') return;
    state = Locale(code);
    ref.read(localStoreProvider).saveLocale(code);
  }

  void toggle() => set(state.languageCode == 'zh' ? 'en' : 'zh');
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

class ProgressNotifier extends Notifier<Progress> {
  @override
  Progress build() => ref.watch(repositoryProvider).current;

  /// Records a completion; returns true if this was the first completion.
  bool complete(int level) {
    final before = state;
    final next = before.complete(level);
    if (identical(next, before)) return false;
    state = next;
    ref.read(repositoryProvider).save(next);
    return true;
  }

  Future<void> sync() async {
    final merged = await ref.read(repositoryProvider).sync();
    if (merged != state) state = state.merge(merged);
  }

  /// Debug only: jump to a stage to preview the hero art.
  void debugReset() {
    state = Progress.empty;
    ref.read(repositoryProvider).save(state);
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, Progress>(ProgressNotifier.new);

/// Loads `assets/levels/levelN.json`.
final levelDefProvider = FutureProvider.family<LevelDef, int>((ref, n) async {
  final raw = await rootBundle.loadString('assets/levels/level$n.json');
  return LevelDef.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});
