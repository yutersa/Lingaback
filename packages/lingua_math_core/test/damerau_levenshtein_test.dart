import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:test/test.dart';

void main() {
  group('TextNormalizer', () {
    const normalizer = TextNormalizer();

    test('Expands English contractions and normalizes apostrophes', () {
      expect(normalizer.normalize("I'm fine"), 'i am fine');
      expect(normalizer.normalize("Don't worry"), 'do not worry');
      expect(normalizer.normalize('He won’t leave!'), 'he will not leave');
      expect(normalizer.normalize("They've arrived..."), 'they have arrived');
      expect(normalizer.normalize('it’s great'), 'it is great');
    });

    test('Strips trailing and extra punctuation and whitespace', () {
      expect(normalizer.normalize('   Hello, World!  ;  '), 'hello world');
      expect(normalizer.normalize('What? Really???'), 'what really');
    });
  });

  group('Damerau-Levenshtein Matcher (Cascade 1)', () {
    final matcher = DamerauLevenshteinMatcher();

    test('Exact match returns 100% accuracy without typos', () {
      final res = matcher.match(
        userAnswer: 'I have a dog',
        correctAnswer: "I've a dog",
      );
      expect(res.isCorrect, isTrue);
      expect(res.hasMinorTypos, isFalse);
      expect(res.accuracyPercentage, 100);
      expect(res.needsSemanticAiCheck, isFalse);
    });

    test(
      'Adjacent transposition on word >= 5 chars forgiven as minor typo',
      () {
        // 'receive' (7 chars) -> 'recieve' (transposition of 'ei')
        final res = matcher.match(
          userAnswer: 'recieve',
          correctAnswer: 'receive',
        );
        expect(res.isCorrect, isTrue);
        expect(res.hasMinorTypos, isTrue);
        expect(res.accuracyPercentage, 92);
        expect(res.editDistance, 1);
        expect(res.needsSemanticAiCheck, isFalse);
      },
    );

    test('Single typo on short words (< 5 chars) is NOT forgiven', () {
      // 'cat' (3 chars) vs 'cot' (distance 1)
      final res = matcher.match(userAnswer: 'cot', correctAnswer: 'cat');
      expect(res.isCorrect, isFalse);
      expect(res.hasMinorTypos, isFalse);
      expect(res.needsSemanticAiCheck, isTrue);
    });

    test('Required grammatical morpheme suffix is strictly protected', () {
      // Target: 'played' with required suffix 'ed'
      // User typed: 'player' (distance 1, length 6 >= 5, but 'ed' is mutated to 'er')
      final res = matcher.match(
        userAnswer: 'player',
        correctAnswer: 'played',
        requiredMorphemeSuffix: 'ed',
      );
      expect(res.isCorrect, isFalse);
      expect(res.needsSemanticAiCheck, isTrue);

      // User typed: 'plsyed' (typo inside root, 'ed' suffix intact)
      final validTypo = matcher.match(
        userAnswer: 'plsyed',
        correctAnswer: 'played',
        requiredMorphemeSuffix: 'ed',
      );
      expect(validTypo.isCorrect, isTrue);
      expect(validTypo.hasMinorTypos, isTrue);
    });

    test('Matches across multiple acceptable answers', () {
      final res = matcher.match(
        userAnswer: 'autumn',
        correctAnswer: 'fall',
        acceptableAnswers: ['autumn', 'the fall'],
      );
      expect(res.isCorrect, isTrue);
      expect(res.hasMinorTypos, isFalse);
      expect(res.matchedAnswer, 'autumn');
    });
  });
}
