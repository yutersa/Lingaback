enum WordPackId() {
  travel,
  techIt,
  phrasalVerbs,
  falseFriends,
  workEmail,
  spokenEnglish,
}

final class const WordPackEntry({
  required final String word,
  required final String translation,
  required final String contextSentence,
});

final class const WordPackDefinition({
  required final WordPackId id,
  required final String cefrRange,
  required final List<WordPackEntry> entries,
});

const List<WordPackDefinition> wordPackCatalog = <WordPackDefinition>[
  WordPackDefinition(
    id: WordPackId.travel,
    cefrRange: 'A2–B1',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'boarding pass',
        translation: 'посадочный талон',
        contextSentence:
            'Please keep your boarding pass ready before reaching the gate.',
      ),
      WordPackEntry(
        word: 'layover',
        translation: 'пересадка, ожидание между рейсами',
        contextSentence:
            'We have a three-hour layover in Istanbul before flying to Rome.',
      ),
      WordPackEntry(
        word: 'baggage claim',
        translation: 'выдача багажа',
        contextSentence:
            'Follow the signs to baggage claim to pick up your suitcase.',
      ),
      WordPackEntry(
        word: 'customs',
        translation: 'таможня',
        contextSentence: 'All international passengers must pass through customs on arrival.',
      ),
      WordPackEntry(
        word: 'carry-on',
        translation: 'ручная кладь',
        contextSentence:
            'My backpack fits easily as a carry-on in the overhead bin.',
      ),
      WordPackEntry(
        word: 'departure gate',
        translation: 'выход на посадку',
        contextSentence:
            'The departure gate changed from B12 to C4 ten minutes ago.',
      ),
      WordPackEntry(
        word: 'itinerary',
        translation: 'маршрут поездки',
        contextSentence:
            'I saved the entire flight and hotel itinerary on my phone.',
      ),
      WordPackEntry(
        word: 'delay',
        translation: 'задержка рейса',
        contextSentence:
            'Heavy fog caused a two-hour delay for evening departures.',
      ),
      WordPackEntry(
        word: 'currency exchange',
        translation: 'обмен валюты',
        contextSentence:
            'Airport currency exchange counters usually charge a higher fee.',
      ),
      WordPackEntry(
        word: 'check-in counter',
        translation: 'стойка регистрации',
        contextSentence:
            'Drop your luggage at the check-in counter at least an hour early.',
      ),
      WordPackEntry(
        word: 'window seat',
        translation: 'место у окна',
        contextSentence:
            'She booked a window seat to watch the mountains during landing.',
      ),
      WordPackEntry(
        word: 'aisle seat',
        translation: 'место у прохода',
        contextSentence:
            'He prefers an aisle seat on long flights to stretch his legs.',
      ),
      WordPackEntry(
        word: 'jet lag',
        translation: 'сбой биоритмов после перелёта',
        contextSentence:
            'Drinking plenty of water helps me recover from jet lag faster.',
      ),
      WordPackEntry(
        word: 'connecting flight',
        translation: 'стыковочный рейс',
        contextSentence: 'We ran across the terminal so we would not miss our connecting flight.',
      ),
      WordPackEntry(
        word: 'reservation',
        translation: 'бронь, бронирование',
        contextSentence:
            'Could you confirm my hotel reservation under the name Sokolov?',
      ),
      WordPackEntry(
        word: 'shuttle bus',
        translation: 'трансферный автобус',
        contextSentence: 'A free shuttle bus leaves for the city center every twenty minutes.',
      ),
      WordPackEntry(
        word: 'lost and found',
        translation: 'бюро находок',
        contextSentence:
            'I left my scarf on the train and reported it at lost and found.',
      ),
      WordPackEntry(
        word: 'round trip',
        translation: 'поездка туда и обратно',
        contextSentence: 'Buying a round trip ticket turned out cheaper than two one-way fares.',
      ),
    ],
  ),
  WordPackDefinition(
    id: WordPackId.techIt,
    cefrRange: 'B1–B2',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'trade-off',
        translation: 'компромисс',
        contextSentence: 'There is always a trade-off between memory usage and response speed.',
      ),
      WordPackEntry(
        word: 'bottleneck',
        translation: 'узкое место',
        contextSentence:
            'Profiling showed that the database query was the main bottleneck.',
      ),
      WordPackEntry(
        word: 'scalability',
        translation: 'масштабируемость',
        contextSentence:
            'We redesigned the queue with horizontal scalability in mind.',
      ),
      WordPackEntry(
        word: 'deploy',
        translation: 'развёртывать, выкатывать релиз',
        contextSentence: 'The pipeline will automatically deploy the new build after tests pass.',
      ),
      WordPackEntry(
        word: 'codebase',
        translation: 'кодовая база',
        contextSentence: 'Clear naming makes it easier for newcomers to navigate the codebase.',
      ),
      WordPackEntry(
        word: 'refactor',
        translation: 'перерабатывать код',
        contextSentence: 'Let us refactor the payment handler before adding another provider.',
      ),
      WordPackEntry(
        word: 'latency',
        translation: 'задержка отклика',
        contextSentence:
            'Moving the cache closer to users cut median latency in half.',
      ),
      WordPackEntry(
        word: 'edge case',
        translation: 'граничный случай',
        contextSentence:
            'We added a test for the empty-list edge case that crashed prod.',
      ),
      WordPackEntry(
        word: 'workaround',
        translation: 'временное обходное решение',
        contextSentence: 'Restarting the worker is only a workaround until we patch the leak.',
      ),
      WordPackEntry(
        word: 'regression',
        translation: 'регрессия, поломка прежней функции',
        contextSentence: 'The integration suite caught a subtle regression in search sorting.',
      ),
      WordPackEntry(
        word: 'maintainable',
        translation: 'удобный в поддержке',
        contextSentence:
            'Small, focused modules keep the project maintainable over time.',
      ),
      WordPackEntry(
        word: 'throughput',
        translation: 'пропускная способность',
        contextSentence:
            'Batching writes doubled our event ingestion throughput.',
      ),
      WordPackEntry(
        word: 'root cause',
        translation: 'первопричина',
        contextSentence: 'During the postmortem we traced the outage to a single root cause.',
      ),
      WordPackEntry(
        word: 'rollback',
        translation: 'откат изменений',
        contextSentence: 'When error rates spiked, the on-call engineer triggered a rollback.',
      ),
      WordPackEntry(
        word: 'dependency',
        translation: 'зависимость',
        contextSentence:
            'Updating that core dependency resolved three security warnings.',
      ),
      WordPackEntry(
        word: 'benchmark',
        translation: 'замер производительности',
        contextSentence:
            'Run the benchmark on the same hardware before comparing results.',
      ),
      WordPackEntry(
        word: 'tech debt',
        translation: 'технический долг',
        contextSentence: 'We reserve one sprint each quarter to pay down critical tech debt.',
      ),
      WordPackEntry(
        word: 'ownership',
        translation: 'зона ответственности',
        contextSentence: 'Taking ownership of the release meant monitoring alerts until morning.',
      ),
    ],
  ),
  WordPackDefinition(
    id: WordPackId.phrasalVerbs,
    cefrRange: 'B1–B2',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'figure out',
        translation: 'разобраться, понять',
        contextSentence: 'It took me ten minutes to figure out how the ticket machine works.',
      ),
      WordPackEntry(
        word: 'turn out',
        translation: 'оказаться',
        contextSentence:
            'The rainy hike turned out to be the highlight of our weekend.',
      ),
      WordPackEntry(
        word: 'put off',
        translation: 'откладывать',
        contextSentence:
            'Do not put off renewing your passport until the last week.',
      ),
      WordPackEntry(
        word: 'run out of',
        translation: 'остаться без чего-либо',
        contextSentence:
            'We ran out of coffee beans right before the morning call.',
      ),
      WordPackEntry(
        word: 'catch up',
        translation: 'наверстать, пообщаться после паузы',
        contextSentence:
            'Let us grab lunch next week and catch up on everything.',
      ),
      WordPackEntry(
        word: 'look forward to',
        translation: 'ждать с нетерпением',
        contextSentence:
            'I look forward to seeing your finished design on Friday.',
      ),
      WordPackEntry(
        word: 'come across',
        translation: 'случайно наткнуться',
        contextSentence: 'I came across a great podcast about modern architecture yesterday.',
      ),
      WordPackEntry(
        word: 'give up',
        translation: 'сдаться, бросить',
        contextSentence:
            'Learning idioms feels tough at first, but do not give up.',
      ),
      WordPackEntry(
        word: 'pick up',
        translation: 'забрать, подхватить',
        contextSentence: 'Can you pick up some fresh bread on your way home?',
      ),
      WordPackEntry(
        word: 'set up',
        translation: 'настроить, организовать',
        contextSentence:
            'She helped me set up a study schedule that actually sticks.',
      ),
      WordPackEntry(
        word: 'carry on',
        translation: 'продолжать',
        contextSentence:
            'Take a short breath and carry on with your presentation.',
      ),
      WordPackEntry(
        word: 'find out',
        translation: 'выяснить, узнать',
        contextSentence:
            'Call the museum to find out when the evening exhibition closes.',
      ),
      WordPackEntry(
        word: 'get along',
        translation: 'ладить',
        contextSentence:
            'Everyone on the new product team gets along really well.',
      ),
      WordPackEntry(
        word: 'show up',
        translation: 'появиться, прийти',
        contextSentence:
            'Half the guests showed up early to help decorate the room.',
      ),
      WordPackEntry(
        word: 'work out',
        translation: 'сложиться, тренироваться',
        contextSentence:
            'Even with the tight schedule, everything worked out smoothly.',
      ),
      WordPackEntry(
        word: 'bring up',
        translation: 'поднять тему',
        contextSentence:
            'Thanks for bringing up the budget question during the review.',
      ),
      WordPackEntry(
        word: 'drop by',
        translation: 'заглянуть в гости',
        contextSentence:
            'Feel free to drop by my desk if you need a second opinion.',
      ),
      WordPackEntry(
        word: 'sort out',
        translation: 'уладить, разобрать',
        contextSentence:
            'Support sorted out the billing mistake within an hour.',
      ),
    ],
  ),
  WordPackDefinition(
    id: WordPackId.falseFriends,
    cefrRange: 'A2–B2',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'actually',
        translation: 'на самом деле',
        contextSentence:
            'The café looks tiny outside, but it is actually quite spacious.',
      ),
      WordPackEntry(
        word: 'sympathetic',
        translation: 'сочувствующий, участливый',
        contextSentence:
            'My manager was very sympathetic when my flight got canceled.',
      ),
      WordPackEntry(
        word: 'fabric',
        translation: 'ткань',
        contextSentence:
            'This summer shirt is made from a light, breathable linen fabric.',
      ),
      WordPackEntry(
        word: 'accurate',
        translation: 'точный',
        contextSentence:
            'The weather forecast was surprisingly accurate all week.',
      ),
      WordPackEntry(
        word: 'pretend',
        translation: 'притворяться',
        contextSentence:
            'He tried to pretend he had read the book before the seminar.',
      ),
      WordPackEntry(
        word: 'magazine',
        translation: 'журнал',
        contextSentence: 'I picked up a travel magazine at the station kiosk.',
      ),
      WordPackEntry(
        word: 'eventually',
        translation: 'в конце концов',
        contextSentence: 'After three wrong turns, we eventually found the hidden courtyard.',
      ),
      WordPackEntry(
        word: 'data',
        translation: 'данные',
        contextSentence:
            'We need cleaner survey data before drawing any conclusions.',
      ),
      WordPackEntry(
        word: 'prospect',
        translation: 'перспектива',
        contextSentence:
            'The prospect of working remotely from the coast sounded exciting.',
      ),
      WordPackEntry(
        word: 'intelligent',
        translation: 'умный, сообразительный',
        contextSentence: 'She asked an intelligent follow-up question that changed our plan.',
      ),
      WordPackEntry(
        word: 'concrete',
        translation: 'бетон, конкретный',
        contextSentence:
            'Give me one concrete example of how the feature helps learners.',
      ),
      WordPackEntry(
        word: 'preservative',
        translation: 'консервант',
        contextSentence: 'This local apple juice is pressed fresh with no added preservatives.',
      ),
      WordPackEntry(
        word: 'chef',
        translation: 'шеф-повар',
        contextSentence:
            'The head chef came out to greet regular guests after dinner.',
      ),
      WordPackEntry(
        word: 'decade',
        translation: 'десятилетие',
        contextSentence:
            'Public transit in the city has transformed over the last decade.',
      ),
      WordPackEntry(
        word: 'argument',
        translation: 'спор, довод',
        contextSentence:
            'They had a brief argument about which route was faster.',
      ),
      WordPackEntry(
        word: 'brilliant',
        translation: 'блестящий, отличный',
        contextSentence:
            'Using short daily stories was a brilliant idea for beginners.',
      ),
      WordPackEntry(
        word: 'familiar',
        translation: 'знакомый',
        contextSentence:
            'Her voice sounded familiar, though we had never met in person.',
      ),
      WordPackEntry(
        word: 'record',
        translation: 'запись, рекорд',
        contextSentence:
            'Keep a written record of all expenses during the business trip.',
      ),
    ],
  ),
  WordPackDefinition(
    id: WordPackId.workEmail,
    cefrRange: 'B1–B2',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'follow up',
        translation: 'вернуться с вопросом, напомнить о себе',
        contextSentence:
            'I am writing to follow up on the proposal I sent last Tuesday.',
      ),
      WordPackEntry(
        word: 'deadline',
        translation: 'крайний срок',
        contextSentence:
            'Could we move the deadline to Thursday so QA has enough time?',
      ),
      WordPackEntry(
        word: 'agenda',
        translation: 'повестка встречи',
        contextSentence:
            'Please share the meeting agenda an hour before the call starts.',
      ),
      WordPackEntry(
        word: 'deliverable',
        translation: 'итоговый результат задачи',
        contextSentence:
            'Our main deliverable for this phase is an interactive prototype.',
      ),
      WordPackEntry(
        word: 'stakeholder',
        translation: 'заинтересованная сторона',
        contextSentence:
            'We invited key stakeholders to review the launch checklist.',
      ),
      WordPackEntry(
        word: 'reschedule',
        translation: 'перенести на другое время',
        contextSentence: 'Would it be possible to reschedule our sync to tomorrow afternoon?',
      ),
      WordPackEntry(
        word: 'clarify',
        translation: 'уточнить, прояснить',
        contextSentence:
            'Could you clarify which metrics we should include in the report?',
      ),
      WordPackEntry(
        word: 'action item',
        translation: 'конкретная задача по итогам встречи',
        contextSentence:
            'I listed every action item and owner at the bottom of the email.',
      ),
      WordPackEntry(
        word: 'brief',
        translation: 'краткая сводка, вводная',
        contextSentence:
            'Here is a quick brief before you meet the client this morning.',
      ),
      WordPackEntry(
        word: 'on the same page',
        translation: 'с общим пониманием, на одной волне',
        contextSentence: 'Let us spend five minutes making sure everyone is on the same page.',
      ),
      WordPackEntry(
        word: 'loop in',
        translation: 'подключить к переписке',
        contextSentence:
            'I am looping in Alex from legal to confirm the contract wording.',
      ),
      WordPackEntry(
        word: 'out of office',
        translation: 'вне офиса, в отпуске',
        contextSentence: 'Maria is out of office until Monday and will reply when she returns.',
      ),
      WordPackEntry(
        word: 'prioritize',
        translation: 'расставить приоритеты',
        contextSentence:
            'Let us prioritize stability fixes ahead of cosmetic tweaks.',
      ),
      WordPackEntry(
        word: 'align',
        translation: 'согласовать позиции',
        contextSentence:
            'Design and engineering met early to align on the release scope.',
      ),
      WordPackEntry(
        word: 'bandwidth',
        translation: 'свободное время и ресурс',
        contextSentence: 'I do not have the bandwidth to take on another workshop this week.',
      ),
      WordPackEntry(
        word: 'minutes',
        translation: 'протокол встречи',
        contextSentence:
            'Thank you for sending out the meeting minutes so promptly.',
      ),
      WordPackEntry(
        word: 'milestone',
        translation: 'ключевой этап',
        contextSentence: 'Shipping the offline mode was our biggest milestone of the quarter.',
      ),
      WordPackEntry(
        word: 'sign off',
        translation: 'утвердить, одобрить',
        contextSentence:
            'Once finance signs off on the quote, we can start production.',
      ),
    ],
  ),
  WordPackDefinition(
    id: WordPackId.spokenEnglish,
    cefrRange: 'B1–C1',
    entries: <WordPackEntry>[
      WordPackEntry(
        word: 'fair enough',
        translation: 'справедливо, согласен',
        contextSentence:
            'Fair enough, let us try your approach first and see how it goes.',
      ),
      WordPackEntry(
        word: 'make sense',
        translation: 'иметь смысл, быть логичным',
        contextSentence:
            'Now that you explained the rule, the whole paragraph makes sense.',
      ),
      WordPackEntry(
        word: 'never mind',
        translation: 'неважно, забудь',
        contextSentence: 'Never mind, I just found my keys in my coat pocket.',
      ),
      WordPackEntry(
        word: 'hang on',
        translation: 'подожди секунду',
        contextSentence:
            'Hang on, let me grab a pen before you read the address.',
      ),
      WordPackEntry(
        word: 'no wonder',
        translation: 'неудивительно',
        contextSentence:
            'You slept four hours? No wonder you feel exhausted today.',
      ),
      WordPackEntry(
        word: 'so far',
        translation: 'пока что, на данный момент',
        contextSentence:
            'So far, the new course feels much more practical than textbooks.',
      ),
      WordPackEntry(
        word: 'to be honest',
        translation: 'честно говоря',
        contextSentence: 'To be honest, I prefer reading short essays to watching long videos.',
      ),
      WordPackEntry(
        word: 'by the way',
        translation: 'кстати',
        contextSentence:
            'By the way, did you end up trying that bakery near the metro?',
      ),
      WordPackEntry(
        word: 'in a nutshell',
        translation: 'в двух словах',
        contextSentence: 'In a nutshell, we simplified the flow from five steps down to two.',
      ),
      WordPackEntry(
        word: 'beats me',
        translation: 'понятия не имею',
        contextSentence:
            'Beats me why the bus stopped three blocks early today.',
      ),
      WordPackEntry(
        word: 'sounds good',
        translation: 'звучит отлично',
        contextSentence: 'Seven o clock at the corner café? Sounds good to me.',
      ),
      WordPackEntry(
        word: 'up to you',
        translation: 'как решишь, на твоё усмотрение',
        contextSentence:
            'We can eat Thai or Italian tonight, it is totally up to you.',
      ),
      WordPackEntry(
        word: 'all set',
        translation: 'всё готово',
        contextSentence:
            'Bags are packed and tickets are downloaded, so we are all set.',
      ),
      WordPackEntry(
        word: 'take it easy',
        translation: 'не переживай, расслабься',
        contextSentence: 'Take it easy this Sunday; you worked late all week.',
      ),
      WordPackEntry(
        word: 'long story short',
        translation: 'короче говоря',
        contextSentence: 'Long story short, we missed the ferry and discovered a great town.',
      ),
      WordPackEntry(
        word: 'my bad',
        translation: 'моя ошибка, виноват',
        contextSentence: 'My bad, I sent you last month’s link by mistake.',
      ),
      WordPackEntry(
        word: 'good call',
        translation: 'отличное решение',
        contextSentence:
            'Bringing umbrellas was a good call—it started pouring right away.',
      ),
      WordPackEntry(
        word: 'kind of',
        translation: 'вроде того, отчасти',
        contextSentence:
            'I was kind of nervous before speaking, then it got much easier.',
      ),
    ],
  ),
];

WordPackDefinition wordPackById(WordPackId id) =>
    wordPackCatalog.firstWhere((pack) => pack.id == id);
