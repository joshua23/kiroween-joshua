import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local_store.dart';
import 'data/remote.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final remote = await bootstrapRemote();
  final container = ProviderContainer(overrides: [
    localStoreProvider.overrideWithValue(LocalStore(PrefsKeyValue(prefs))),
    remoteProvider.overrideWithValue(remote),
  ]);
  // Merge remote progress in the background; play never waits on it.
  container.read(progressProvider.notifier).sync();
  runApp(UncontrolledProviderScope(container: container, child: const KiroweenApp()));
}
