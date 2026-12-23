import 'package:flutter/widgets.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
