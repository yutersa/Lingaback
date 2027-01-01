import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
sealed class const ExternalLaunchAction();

@immutable
final class const OpenMiniReaderAction(final String text)
    extends ExternalLaunchAction {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenMiniReaderAction && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'OpenMiniReaderAction(text: $text)';
}

@immutable
final class const OpenRouteAction(final String route)
    extends ExternalLaunchAction {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenRouteAction && other.route == route;

  @override
  int get hashCode => route.hashCode;

  @override
  String toString() => 'OpenRouteAction(route: $route)';
}

@immutable
final class const PendingCapturedWord({
  required final String id,
  required final String word,
  required final String translation,
  final String? contextSentence,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PendingCapturedWord &&
          other.id == id &&
          other.word == word &&
          other.translation == translation &&
          other.contextSentence == contextSentence;

  @override
  int get hashCode => Object.hash(id, word, translation, contextSentence);

  @override
  String toString() =>
      'PendingCapturedWord(id: $id, word: $word, translation: $translation, contextSentence: $contextSentence)';
}

@immutable
final class const HomeWidgetSnapshot({
  required final String cefrLevel,
  required final int currentStreak,
  required final int dailyXpEarned,
  required final int dailyGoalXp,
  required final int dueVocabCount,
  required final String localeCode,
}) {
  Map<String, Object> toChannelPayload() => <String, Object>{
    'cefrLevel': cefrLevel,
    'currentStreak': currentStreak,
    'dailyXpEarned': dailyXpEarned,
    'dailyGoalXp': dailyGoalXp,
    'dueVocabCount': dueVocabCount,
    'localeCode': localeCode,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeWidgetSnapshot &&
          other.cefrLevel == cefrLevel &&
          other.currentStreak == currentStreak &&
          other.dailyXpEarned == dailyXpEarned &&
          other.dailyGoalXp == dailyGoalXp &&
          other.dueVocabCount == dueVocabCount &&
          other.localeCode == localeCode;

  @override
  int get hashCode => Object.hash(
    cefrLevel,
    currentStreak,
    dailyXpEarned,
    dailyGoalXp,
    dueVocabCount,
    localeCode,
  );

  @override
  String toString() =>
      'HomeWidgetSnapshot(cefrLevel: $cefrLevel, currentStreak: $currentStreak, dailyXpEarned: $dailyXpEarned, dailyGoalXp: $dailyGoalXp, dueVocabCount: $dueVocabCount, localeCode: $localeCode)';
}

abstract interface class AndroidPlatformBridge() {
  Stream<ExternalLaunchAction> get actions;

  Future<ExternalLaunchAction?> consumeInitialAction();

  Future<List<PendingCapturedWord>> drainCapturedWords();

  Future<void> updateHomeWidget(HomeWidgetSnapshot snapshot);

  Future<bool> requestPinHomeWidget();

  Future<bool> shareTextFile({
    required String fileName,
    required String mimeType,
    required String content,
    String? subject,
  });

  void dispose();
}

final class MethodChannelAndroidPlatformBridge({MethodChannel? channel})
    implements AndroidPlatformBridge {
  this {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const String channelName = 'yazykoved/platform_bridge';

  final MethodChannel _channel = channel ?? const MethodChannel(channelName);
  final StreamController<ExternalLaunchAction> _actionsController =
      StreamController<ExternalLaunchAction>.broadcast();

  @override
  Stream<ExternalLaunchAction> get actions => _actionsController.stream;

  @override
  Future<ExternalLaunchAction?> consumeInitialAction() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('consumeInitialAction');
      return parseExternalLaunchAction(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<List<PendingCapturedWord>> drainCapturedWords() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('drainCapturedWords');
      return parseCapturedWords(raw);
    } on MissingPluginException {
      return const <PendingCapturedWord>[];
    } on PlatformException {
      return const <PendingCapturedWord>[];
    }
  }

  @override
  Future<void> updateHomeWidget(HomeWidgetSnapshot snapshot) async {
    try {
      await _channel.invokeMethod<void>(
        'updateHomeWidget',
        snapshot.toChannelPayload(),
      );
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<bool> requestPinHomeWidget() async {
    try {
      final pinned = await _channel.invokeMethod<bool>('requestPinHomeWidget');
      return pinned ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> shareTextFile({
    required String fileName,
    required String mimeType,
    required String content,
    String? subject,
  }) async {
    try {
      final shared = await _channel.invokeMethod<bool>(
        'shareTextFile',
        <String, Object?>{
          'fileName': fileName,
          'mimeType': mimeType,
          'content': content,
          'subject': subject,
        },
      );
      return shared ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    if (!_actionsController.isClosed) {
      unawaited(_actionsController.close());
    }
  }

  Future<Object?> _handleNativeCall(MethodCall call) {
    if (call.method == 'onExternalAction') {
      final action = parseExternalLaunchAction(call.arguments);
      if (action != null && !_actionsController.isClosed) {
        _actionsController.add(action);
      }
    }
    return Future<Object?>.value();
  }

  static ExternalLaunchAction? parseExternalLaunchAction(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }
    return switch (raw['type']) {
      'mini_reader' => switch (raw['text']) {
        final String text when text.trim().isNotEmpty => OpenMiniReaderAction(
          text.trim(),
        ),
        _ => null,
      },
      'route' => switch (raw['route']) {
        final String route when route.trim().isNotEmpty => OpenRouteAction(
          route.trim(),
        ),
        _ => null,
      },
      _ => null,
    };
  }

  static List<PendingCapturedWord> parseCapturedWords(Object? raw) {
    if (raw is! List<Object?>) {
      return const <PendingCapturedWord>[];
    }
    final words = <PendingCapturedWord>[];
    for (final item in raw) {
      if (item is! Map<Object?, Object?>) {
        continue;
      }
      final rawId = item['id'];
      final rawWord = item['word'];
      final rawTranslation = item['translation'];
      if (rawId is! String || rawWord is! String || rawTranslation is! String) {
        continue;
      }
      final id = rawId.trim();
      final word = rawWord.trim();
      final translation = rawTranslation.trim();
      if (id.isEmpty || word.isEmpty || translation.isEmpty) {
        continue;
      }
      final rawContext = item['contextSentence'];
      final contextSentence = switch (rawContext) {
        final String value when value.trim().isNotEmpty => value.trim(),
        _ => null,
      };
      words.add(
        PendingCapturedWord(
          id: id,
          word: word,
          translation: translation,
          contextSentence: contextSentence,
        ),
      );
    }
    return List<PendingCapturedWord>.unmodifiable(words);
  }
}

final class const NoopAndroidPlatformBridge() implements AndroidPlatformBridge {
  @override
  Stream<ExternalLaunchAction> get actions =>
      const Stream<ExternalLaunchAction>.empty();

  @override
  Future<ExternalLaunchAction?> consumeInitialAction() =>
      Future<ExternalLaunchAction?>.value();

  @override
  Future<List<PendingCapturedWord>> drainCapturedWords() =>
      Future<List<PendingCapturedWord>>.value(const <PendingCapturedWord>[]);

  @override
  Future<void> updateHomeWidget(HomeWidgetSnapshot snapshot) =>
      Future<void>.value();

  @override
  Future<bool> requestPinHomeWidget() => Future<bool>.value(false);

  @override
  Future<bool> shareTextFile({
    required String fileName,
    required String mimeType,
    required String content,
    String? subject,
  }) => Future<bool>.value(false);

  @override
  void dispose() {}
}
