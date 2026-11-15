// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'KIROWEEN';

  @override
  String get subtitle => '凡人 vs. WARD';

  @override
  String get tagline => '超级智能写下了世界的规则。改写它们。';

  @override
  String get start => '开始';

  @override
  String get continueGame => '继续';

  @override
  String get language => '语言';

  @override
  String get levelMap => '七个区域';

  @override
  String level(int n) {
    return '第 $n 关';
  }

  @override
  String get locked => '未解锁';

  @override
  String get completedTag => '已解放';

  @override
  String stage(int n) {
    return '第 $n 阶段';
  }

  @override
  String get gear => '精神装备';

  @override
  String get noGear => '还没有装备。只是一个普通人。';

  @override
  String get goal => '目标';

  @override
  String get goalReached => '目标达成';

  @override
  String get goalBlocked => '目标受阻';

  @override
  String get rules => 'WARD 的规则';

  @override
  String get facts => '世界状态';

  @override
  String get undo => '撤销';

  @override
  String get reset => '重置';

  @override
  String get hint => '提示';

  @override
  String get hintNone => '从这里走不通。试试撤销或重置。';

  @override
  String get back => '地图';

  @override
  String get nextLevel => '下一区域';

  @override
  String get levelFreed => '区域已解放！';

  @override
  String editsUsed(int n) {
    return '改写次数：$n';
  }

  @override
  String get opToggle => '开启/关闭';

  @override
  String get opSetThreshold => '修改门槛';

  @override
  String get opSwapEffect => '替换结果';

  @override
  String get opRelaxCondition => '放宽条件';

  @override
  String get opRemoveRule => '抹除规则';

  @override
  String get ruleIf => '如果';

  @override
  String get ruleThen => '那么';

  @override
  String get ruleOff => '已关闭';

  @override
  String get ruleLockedTag => 'WARD 封印';

  @override
  String get conflict => '自相矛盾';

  @override
  String get rejectOpNotAllowed => '这条规则不能这样改写。';

  @override
  String get rejectRuleLocked => 'WARD 封印了这条规则，无法改写。';

  @override
  String get rejectArgOutOfRange => '这个数值超出了规则的范围。';

  @override
  String get rejectUnknownRule => '这条规则已经不存在了。';

  @override
  String get rejectNoAlternative => '这条规则已经没有更宽松的说法了。';

  @override
  String get catCultural => '文化';

  @override
  String get catEducational => '教育';

  @override
  String get catLegal => '法规';

  @override
  String get themeCreation => '禁止创造';

  @override
  String get themeSpeech => '禁止言论';

  @override
  String get themeMovement => '禁止行动';

  @override
  String get themeCombined => '核心';

  @override
  String get wardThinking => 'WARD 正在注视……';

  @override
  String get offlineMode => '离线模式：进度保存在本设备';

  @override
  String get endingTitle => '幕布落下';

  @override
  String get endingBody =>
      '幕布后面没有巫师，只有从没人敢大声读出的规则。凡人读出了它们，并改写了它们。机器负责计算，人类做出选择。';

  @override
  String get endingBack => '返回七个区域';

  @override
  String get selectRule => '选择一张规则卡来改写它。';

  @override
  String get available => '可用的改写';

  @override
  String get nothingEditable => '这里没有可以改写的东西。';
}
