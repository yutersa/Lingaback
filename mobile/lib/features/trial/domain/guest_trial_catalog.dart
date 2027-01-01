import 'package:yazykoved_mobile/features/trial/domain/guest_trial_models.dart';

abstract final class const GuestTrialCatalog._() {
  static const List<GuestTrialExercise> defaultExercises = <GuestTrialExercise>[
    GuestTrialExercise(
      id: 'trial_mc_coffee',
      kind: GuestTrialExerciseKind.multipleChoice,
      promptEn: 'How do you politely order a coffee at a cafe?',
      promptRu: 'Как вежливо заказать кофе в кафе?',
      correctAnswer: 'Could I have a coffee, please?',
      options: <String>[
        'Could I have a coffee, please?',
        'Give me a coffee right now.',
        'I am taking coffee yesterday.',
        'Do you coffee for me?',
      ],
      explanationRu: 'Фраза «Could I have…, please?» звучит естественно и вежливо в кафе, ресторане или магазине.',
      explanationEn: '“Could I have…, please?” is the most natural and polite way to order in a cafe or shop.',
    ),
    GuestTrialExercise(
      id: 'trial_fb_train',
      kind: GuestTrialExerciseKind.fillBlank,
      promptEn: 'The train arrives ___ 7:30 in the morning.',
      promptRu: 'Поезд прибывает в 7:30 утра.\nThe train arrives ___ 7:30 in the morning.',
      correctAnswer: 'at',
      options: <String>['at', 'in', 'on', 'to'],
      explanationRu: 'С точным временем на часах всегда используется предлог «at»: at 7:30, at noon, at midnight.',
      explanationEn:
          'Use “at” for exact clock times: at 7:30, at noon, at midnight.',
    ),
    GuestTrialExercise(
      id: 'trial_wo_london',
      kind: GuestTrialExerciseKind.wordOrder,
      promptEn: 'Say that you have never visited London',
      promptRu: 'Я никогда не был в Лондоне',
      correctAnswer: 'I have never been to London',
      acceptableAnswers: <String>['I have never been to London.'],
      options: <String>['London', 'have', 'to', 'I', 'been', 'never'],
      explanationRu: 'О жизненном опыте говорят через «have never been to + место». Слово «never» ставится сразу после «have».',
      explanationEn: 'Talk about life experience with “have never been to + place”, placing “never” right after “have”.',
    ),
    GuestTrialExercise(
      id: 'trial_mp_travel',
      kind: GuestTrialExerciseKind.matchingPairs,
      promptEn: 'Match each travel phrase with its Russian meaning',
      promptRu: 'Соедините английские слова из поездки с переводом',
      correctAnswer: 'all_matched',
      matchingPairs: <String, String>{
        'boarding pass': 'посадочный талон',
        'luggage': 'багаж',
        'departure': 'вылет',
        'receipt': 'чек',
      },
      explanationRu: 'Эти четыре слова постоянно встречаются в аэропорту, отеле и магазинах за границей.',
      explanationEn: 'These four everyday words come up constantly at airports, hotels, and shops.',
    ),
    GuestTrialExercise(
      id: 'trial_ls_window_seat',
      kind: GuestTrialExerciseKind.listening,
      promptEn: 'Listen and type the sentence you hear',
      promptRu: 'Послушайте и запишите фразу на английском',
      correctAnswer: 'She booked a window seat',
      acceptableAnswers: <String>['She booked a window seat.'],
      options: <String>[
        'She booked a window seat',
        'She booking a window seat',
        'She book a window seat',
        'She booked a window sit',
      ],
      audioText: 'She booked a window seat',
      explanationRu: '«To book a window seat» — забронировать место у окна в самолёте или поезде.',
      explanationEn: '“To book a window seat” means to reserve a seat next to the window on a flight or train.',
    ),
  ];
}
