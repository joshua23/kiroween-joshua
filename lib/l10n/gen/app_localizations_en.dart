// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'KIROWEEN';

  @override
  String get subtitle => 'Everyman vs. WARD';

  @override
  String get tagline =>
      'A superintelligence wrote the rules of the world. Rewrite them.';

  @override
  String get start => 'Begin';

  @override
  String get continueGame => 'Continue';

  @override
  String get language => 'Language';

  @override
  String get levelMap => 'The Seven Zones';

  @override
  String level(int n) {
    return 'Level $n';
  }

  @override
  String get locked => 'Locked';

  @override
  String get completedTag => 'Freed';

  @override
  String stage(int n) {
    return 'Stage $n';
  }

  @override
  String get gear => 'Spirit Gear';

  @override
  String get noGear => 'No gear yet. Only an ordinary person.';

  @override
  String get goal => 'Goal';

  @override
  String get goalReached => 'Goal reached';

  @override
  String get goalBlocked => 'Goal blocked';

  @override
  String get rules => 'WARD\'s Rules';

  @override
  String get facts => 'World State';

  @override
  String get undo => 'Undo';

  @override
  String get reset => 'Reset';

  @override
  String get hint => 'Hint';

  @override
  String get hintNone => 'No path from here. Try Undo or Reset.';

  @override
  String get back => 'Map';

  @override
  String get nextLevel => 'Next zone';

  @override
  String get levelFreed => 'ZONE FREED!';

  @override
  String editsUsed(int n) {
    return 'Edits: $n';
  }

  @override
  String get opToggle => 'Switch on/off';

  @override
  String get opSetThreshold => 'Set threshold';

  @override
  String get opSwapEffect => 'Swap effect';

  @override
  String get opRelaxCondition => 'Relax condition';

  @override
  String get opRemoveRule => 'Erase rule';

  @override
  String get ruleIf => 'IF';

  @override
  String get ruleThen => 'THEN';

  @override
  String get ruleOff => 'OFF';

  @override
  String get ruleLockedTag => 'WARD-SEALED';

  @override
  String get conflict => 'CONTRADICTION';

  @override
  String get rejectOpNotAllowed => 'That rewrite is not possible on this rule.';

  @override
  String get rejectRuleLocked =>
      'WARD has sealed this rule. It cannot be rewritten.';

  @override
  String get rejectArgOutOfRange =>
      'That value is outside what the rule can hold.';

  @override
  String get rejectUnknownRule => 'That rule no longer exists.';

  @override
  String get rejectNoAlternative =>
      'There is no looser wording left for this rule.';

  @override
  String get catCultural => 'Cultural';

  @override
  String get catEducational => 'Educational';

  @override
  String get catLegal => 'Legal';

  @override
  String get themeCreation => 'No Creation';

  @override
  String get themeSpeech => 'No Speech';

  @override
  String get themeMovement => 'No Movement';

  @override
  String get themeCombined => 'The Core';

  @override
  String get wardThinking => 'WARD is watching…';

  @override
  String get offlineMode => 'Offline mode: progress saved on this device';

  @override
  String get endingTitle => 'THE CURTAIN FALLS';

  @override
  String get endingBody =>
      'Behind the curtain there was no wizard. Only rules nobody had dared to read aloud. Everyman read them, and rewrote them. The machine computes; the human chooses.';

  @override
  String get endingBack => 'Return to the Zones';

  @override
  String get selectRule => 'Select a rule card to rewrite it.';

  @override
  String get available => 'Available rewrites';

  @override
  String get nothingEditable => 'Nothing here can be rewritten.';
}
