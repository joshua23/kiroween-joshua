import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'KIROWEEN'**
  String get appTitle;

  /// No description provided for @subtitle.
  ///
  /// In en, this message translates to:
  /// **'Everyman vs. WARD'**
  String get subtitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'A superintelligence wrote the rules of the world. Rewrite them.'**
  String get tagline;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Begin'**
  String get start;

  /// No description provided for @continueGame.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueGame;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @levelMap.
  ///
  /// In en, this message translates to:
  /// **'The Seven Zones'**
  String get levelMap;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level {n}'**
  String level(int n);

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @completedTag.
  ///
  /// In en, this message translates to:
  /// **'Freed'**
  String get completedTag;

  /// No description provided for @stage.
  ///
  /// In en, this message translates to:
  /// **'Stage {n}'**
  String stage(int n);

  /// No description provided for @gear.
  ///
  /// In en, this message translates to:
  /// **'Spirit Gear'**
  String get gear;

  /// No description provided for @noGear.
  ///
  /// In en, this message translates to:
  /// **'No gear yet. Only an ordinary person.'**
  String get noGear;

  /// No description provided for @goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goal;

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalBlocked.
  ///
  /// In en, this message translates to:
  /// **'Goal blocked'**
  String get goalBlocked;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'WARD\'s Rules'**
  String get rules;

  /// No description provided for @facts.
  ///
  /// In en, this message translates to:
  /// **'World State'**
  String get facts;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// No description provided for @hintNone.
  ///
  /// In en, this message translates to:
  /// **'No path from here. Try Undo or Reset.'**
  String get hintNone;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get back;

  /// No description provided for @nextLevel.
  ///
  /// In en, this message translates to:
  /// **'Next zone'**
  String get nextLevel;

  /// No description provided for @levelFreed.
  ///
  /// In en, this message translates to:
  /// **'ZONE FREED!'**
  String get levelFreed;

  /// No description provided for @editsUsed.
  ///
  /// In en, this message translates to:
  /// **'Edits: {n}'**
  String editsUsed(int n);

  /// No description provided for @opToggle.
  ///
  /// In en, this message translates to:
  /// **'Switch on/off'**
  String get opToggle;

  /// No description provided for @opSetThreshold.
  ///
  /// In en, this message translates to:
  /// **'Set threshold'**
  String get opSetThreshold;

  /// No description provided for @opSwapEffect.
  ///
  /// In en, this message translates to:
  /// **'Swap effect'**
  String get opSwapEffect;

  /// No description provided for @opRelaxCondition.
  ///
  /// In en, this message translates to:
  /// **'Relax condition'**
  String get opRelaxCondition;

  /// No description provided for @opRemoveRule.
  ///
  /// In en, this message translates to:
  /// **'Erase rule'**
  String get opRemoveRule;

  /// No description provided for @ruleIf.
  ///
  /// In en, this message translates to:
  /// **'IF'**
  String get ruleIf;

  /// No description provided for @ruleThen.
  ///
  /// In en, this message translates to:
  /// **'THEN'**
  String get ruleThen;

  /// No description provided for @ruleOff.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get ruleOff;

  /// No description provided for @ruleLockedTag.
  ///
  /// In en, this message translates to:
  /// **'WARD-SEALED'**
  String get ruleLockedTag;

  /// No description provided for @conflict.
  ///
  /// In en, this message translates to:
  /// **'CONTRADICTION'**
  String get conflict;

  /// No description provided for @rejectOpNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'That rewrite is not possible on this rule.'**
  String get rejectOpNotAllowed;

  /// No description provided for @rejectRuleLocked.
  ///
  /// In en, this message translates to:
  /// **'WARD has sealed this rule. It cannot be rewritten.'**
  String get rejectRuleLocked;

  /// No description provided for @rejectArgOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'That value is outside what the rule can hold.'**
  String get rejectArgOutOfRange;

  /// No description provided for @rejectUnknownRule.
  ///
  /// In en, this message translates to:
  /// **'That rule no longer exists.'**
  String get rejectUnknownRule;

  /// No description provided for @rejectNoAlternative.
  ///
  /// In en, this message translates to:
  /// **'There is no looser wording left for this rule.'**
  String get rejectNoAlternative;

  /// No description provided for @catCultural.
  ///
  /// In en, this message translates to:
  /// **'Cultural'**
  String get catCultural;

  /// No description provided for @catEducational.
  ///
  /// In en, this message translates to:
  /// **'Educational'**
  String get catEducational;

  /// No description provided for @catLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get catLegal;

  /// No description provided for @themeCreation.
  ///
  /// In en, this message translates to:
  /// **'No Creation'**
  String get themeCreation;

  /// No description provided for @themeSpeech.
  ///
  /// In en, this message translates to:
  /// **'No Speech'**
  String get themeSpeech;

  /// No description provided for @themeMovement.
  ///
  /// In en, this message translates to:
  /// **'No Movement'**
  String get themeMovement;

  /// No description provided for @themeCombined.
  ///
  /// In en, this message translates to:
  /// **'The Core'**
  String get themeCombined;

  /// No description provided for @wardThinking.
  ///
  /// In en, this message translates to:
  /// **'WARD is watching…'**
  String get wardThinking;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline mode: progress saved on this device'**
  String get offlineMode;

  /// No description provided for @endingTitle.
  ///
  /// In en, this message translates to:
  /// **'THE CURTAIN FALLS'**
  String get endingTitle;

  /// No description provided for @endingBody.
  ///
  /// In en, this message translates to:
  /// **'Behind the curtain there was no wizard. Only rules nobody had dared to read aloud. Everyman read them, and rewrote them. The machine computes; the human chooses.'**
  String get endingBody;

  /// No description provided for @endingBack.
  ///
  /// In en, this message translates to:
  /// **'Return to the Zones'**
  String get endingBack;

  /// No description provided for @selectRule.
  ///
  /// In en, this message translates to:
  /// **'Select a rule card to rewrite it.'**
  String get selectRule;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available rewrites'**
  String get available;

  /// No description provided for @nothingEditable.
  ///
  /// In en, this message translates to:
  /// **'Nothing here can be rewritten.'**
  String get nothingEditable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
