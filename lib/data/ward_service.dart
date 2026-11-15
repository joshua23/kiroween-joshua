import 'dart:async';

import '../l10n/content.dart';
import 'remote.dart';

enum WardEvent { intro, edit, fail, goal, talk }

class WardLine {
  const WardLine(this.text, {required this.fallback});
  final String text;
  final bool fallback;
}

/// Gets WARD's next line. The LLM only narrates: nothing returned here is
/// ever read by the rule engine. Any failure yields an authored line.
class WardService {
  WardService(this.remote, {this.timeout = const Duration(seconds: 8)});
  final Remote remote;
  final Duration timeout;

  static const maxPlayerText = 1000;
  static const maxLine = 280;

  String fallback(String locale, int level, WardEvent event, int editCount) {
    switch (event) {
      case WardEvent.intro:
        return tr(locale, 'ward.l$level.intro');
      case WardEvent.goal:
        return tr(locale, 'ward.l$level.win');
      default:
        final lines = fallbackLines(locale, level);
        if (lines.isEmpty) return tr(locale, 'ward.l1.fb1');
        return lines[editCount % lines.length];
    }
  }

  Future<WardLine> say({
    required int level,
    required String locale,
    required WardEvent event,
    required int editCount,
    String playerText = '',
    String ruleSummary = '',
  }) async {
    final fb = WardLine(fallback(locale, level, event, editCount), fallback: true);
    if (!remote.available) return fb;
    final text = playerText.length > maxPlayerText ? playerText.substring(0, maxPlayerText) : playerText;
    try {
      final body = await remote.wardenChat({
        'level': level,
        'locale': locale == 'zh' ? 'zh-Hans' : 'en',
        'event': switch (event) {
          WardEvent.goal => 'goal',
          WardEvent.fail => 'fail',
          WardEvent.talk => 'talk',
          WardEvent.intro => 'intro',
          WardEvent.edit => 'edit',
        },
        'playerText': text,
        'ruleSummary': ruleSummary.length > 2000 ? ruleSummary.substring(0, 2000) : ruleSummary,
      }).timeout(timeout);
      final line = body['line'];
      if (line is! String) return fb;
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.length > maxLine) return fb;
      if (body['fallback'] == true) return WardLine(fb.text, fallback: true);
      return WardLine(trimmed, fallback: false);
    } catch (_) {
      return fb;
    }
  }
}
