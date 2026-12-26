final class const ReadingTextToken({
  required final String text,
  required final int start,
  required final int end,
  required final bool isWord,
});

final RegExp _readingWordPattern = RegExp(
  r"[\p{L}]+(?:['’-][\p{L}]+)*",
  unicode: true,
);

const Set<String> _commonAbbreviations = <String>{
  'mr',
  'mrs',
  'ms',
  'dr',
  'prof',
  'st',
  'vs',
  'etc',
  'jr',
  'sr',
  'fig',
  'no',
  'inc',
  'ltd',
  'vol',
  'e.g',
  'i.e',
};

const String _closingPunctuation = '"\'”’)]»';

List<ReadingTextToken> tokenizeReadingParagraph(String text) {
  if (text.isEmpty) {
    return const <ReadingTextToken>[];
  }
  final tokens = <ReadingTextToken>[];
  var cursor = 0;
  for (final match in _readingWordPattern.allMatches(text)) {
    if (match.start > cursor) {
      tokens.add(
        ReadingTextToken(
          text: text.substring(cursor, match.start),
          start: cursor,
          end: match.start,
          isWord: false,
        ),
      );
    }
    tokens.add(
      ReadingTextToken(
        text: text.substring(match.start, match.end),
        start: match.start,
        end: match.end,
        isWord: true,
      ),
    );
    cursor = match.end;
  }
  if (cursor < text.length) {
    tokens.add(
      ReadingTextToken(
        text: text.substring(cursor),
        start: cursor,
        end: text.length,
        isWord: false,
      ),
    );
  }
  return List<ReadingTextToken>.unmodifiable(tokens);
}

String extractContextSentence(
  String paragraphText,
  int wordStart,
  int wordEnd, {
  int maxLength = 500,
}) {
  if (paragraphText.trim().isEmpty || maxLength <= 0) {
    return '';
  }
  final length = paragraphText.length;
  final clampedStart = wordStart.clamp(0, length);
  final clampedEnd = wordEnd.clamp(clampedStart, length);

  var sentenceStart = 0;
  for (var i = clampedStart - 1; i >= 0; i--) {
    if (_isSentenceBreakAt(paragraphText, i)) {
      var candidate = i + 1;
      while (candidate < clampedStart &&
          _isClosingChar(paragraphText[candidate])) {
        candidate++;
      }
      sentenceStart = candidate;
      break;
    }
  }

  var sentenceEnd = length;
  for (var i = clampedEnd; i < length; i++) {
    if (_isSentenceBreakAt(paragraphText, i)) {
      var candidate = paragraphText[i] == '\n' ? i : i + 1;
      while (candidate < length && _isClosingChar(paragraphText[candidate])) {
        candidate++;
      }
      sentenceEnd = candidate;
      break;
    }
  }

  final rawSlice = paragraphText.substring(sentenceStart, sentenceEnd);
  final normalized = rawSlice.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normalized.length <= maxLength) {
    return normalized;
  }

  final targetWord = paragraphText
      .substring(clampedStart, clampedEnd)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final wordOffsetInNormalized = targetWord.isEmpty
      ? 0
      : normalized.indexOf(targetWord);
  if (wordOffsetInNormalized < 0) {
    return normalized.substring(0, maxLength).trim();
  }

  final halfWindow = (maxLength - targetWord.length) ~/ 2;
  var windowStart = (wordOffsetInNormalized - halfWindow).clamp(
    0,
    normalized.length - maxLength,
  );
  var windowEnd = windowStart + maxLength;
  if (windowStart > 0) {
    final nextSpace = normalized.indexOf(' ', windowStart);
    if (nextSpace > windowStart && nextSpace < wordOffsetInNormalized) {
      windowStart = nextSpace + 1;
    }
  }
  if (windowEnd < normalized.length) {
    final prevSpace = normalized.lastIndexOf(' ', windowEnd);
    if (prevSpace > wordOffsetInNormalized + targetWord.length) {
      windowEnd = prevSpace;
    }
  }
  return normalized.substring(windowStart, windowEnd).trim();
}

bool _isClosingChar(String ch) => _closingPunctuation.contains(ch);

bool _isWhitespace(String ch) =>
    ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r';

bool _isDigit(String ch) => ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;

bool _isAsciiLetter(String ch) {
  final code = ch.codeUnitAt(0);
  return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
}

bool _isSentenceBreakAt(String text, int index) {
  final ch = text[index];
  if (ch == '\n' || ch == '!' || ch == '?' || ch == '…') {
    return true;
  }
  if (ch != '.') {
    return false;
  }
  if (index > 0 &&
      index + 1 < text.length &&
      _isDigit(text[index - 1]) &&
      _isDigit(text[index + 1])) {
    return false;
  }
  if (index + 1 < text.length) {
    final next = text[index + 1];
    if (!_isWhitespace(next) && !_isClosingChar(next)) {
      return false;
    }
  }
  var tokenStart = index;
  while (tokenStart > 0 &&
      (_isAsciiLetter(text[tokenStart - 1]) || text[tokenStart - 1] == '.')) {
    tokenStart--;
  }
  final prefix = text.substring(tokenStart, index).toLowerCase();
  if (_commonAbbreviations.contains(prefix)) {
    return false;
  }
  if (prefix.length == 1 && _isAsciiLetter(prefix)) {
    return false;
  }
  if (prefix.contains('.') &&
      prefix.split('.').every((part) => part.length == 1)) {
    return false;
  }
  return true;
}
