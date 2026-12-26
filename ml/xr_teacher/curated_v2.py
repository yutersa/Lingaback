from dataclasses import dataclass
from typing import Final

from ml.xr_teacher.schemas import (
    GRAMMAR_NODE_CODES,
    SYSTEM_PROMPT_XR_TEACHER,
    extract_tool_calls,
    format_tool_call_block,
)


@dataclass(frozen=True, slots=True)
class PolysemySenseSpec:
    word: str
    ipa: str
    cefr: str
    sense_tag: str
    sentence: str
    translation_ru: str
    note_ru: str
    explanation_en: str


@dataclass(frozen=True, slots=True)
class PronunciationItemSpec:
    slug: str
    cefr: str
    user_en: str
    target_phrase: str
    slow_mode: bool
    reply_en: str
    tip_ru: str
    emit_retry: bool


@dataclass(frozen=True, slots=True)
class FreeformQaSpec:
    slug: str
    track: str
    cefr: str
    user_text: str
    assistant_text: str
    topic_code: str | None = None
    mistake_summary: str | None = None


POLYSEMY_SENSES: Final[tuple[PolysemySenseSpec, ...]] = (
    PolysemySenseSpec(
        "match", "/mætʃ/", "A2", "firestick",
        "He lit a dry match to start the camp stove.",
        "спичка",
        "Здесь «match» — именно спичка, а не спортивная игра.",
        '"Match" means a thin stick used to make a small flame here.',
    ),
    PolysemySenseSpec(
        "match", "/mætʃ/", "A2", "game",
        "Our school won the final football match on Sunday.",
        "матч, игра",
        "В спортивном контексте «match» переводится как «матч» или «игра».",
        '"Match" refers to a sports game between two teams in this sentence.',
    ),
    PolysemySenseSpec(
        "bank", "/bæŋk/", "A2", "river",
        "Children skipped flat stones from the muddy river bank.",
        "берег реки",
        "Рядом с водой «bank» означает «берег», а не финансовый банк.",
        '"Bank" means the sloping land beside a river here.',
    ),
    PolysemySenseSpec(
        "bank", "/bæŋk/", "A1", "finance",
        "She walked to the corner bank to exchange euros.",
        "банк",
        "Когда речь о деньгах или валюте, «bank» — это «банк».",
        '"Bank" is a place where you keep or exchange money.',
    ),
    PolysemySenseSpec(
        "bat", "/bæt/", "B1", "animal",
        "A small brown bat flew silently past the attic window.",
        "летучая мышь",
        "В этом предложении «bat» — летучая мышь, а не спортивная бита.",
        '"Bat" means a flying mammal active at night here.',
    ),
    PolysemySenseSpec(
        "bat", "/bæt/", "A2", "sports",
        "He gripped the wooden bat firmly before the pitch.",
        "бита",
        "В бейсболе и крикете «bat» переводится как «бита».",
        '"Bat" is the wooden stick used to hit the ball in this context.',
    ),
    PolysemySenseSpec(
        "light", "/laɪt/", "A1", "lamp",
        "Could you switch on the desk light before reading?",
        "свет, лампа",
        "С глаголом «switch on» слово «light» означает «свет» или «лампу».",
        '"Light" means the lamp or brightness in a room here.',
    ),
    PolysemySenseSpec(
        "light", "/laɪt/", "A2", "weight",
        "Take a light backpack for the two-hour city walk.",
        "лёгкий",
        "Как прилагательное перед вещами «light» переводится «лёгкий по весу».",
        '"Light" describes something that does not weigh much.',
    ),
    PolysemySenseSpec(
        "spring", "/sprɪŋ/", "A2", "season",
        "Wild tulips bloom across the park every spring.",
        "весна",
        "Если речь о времени года и цветах, «spring» — это «весна».",
        '"Spring" names the season between winter and summer.',
    ),
    PolysemySenseSpec(
        "spring", "/sprɪŋ/", "B2", "coil",
        "A loose metal spring rattled inside the old sofa cushion.",
        "пружина",
        "Внутри мебели или механизма «spring» означает «пружина».",
        '"Spring" means a coiled piece of metal that bounces back here.',
    ),
    PolysemySenseSpec(
        "spring", "/sprɪŋ/", "B2", "water",
        "Hikers refilled their bottles from a cold mountain spring.",
        "родник, источник",
        "В горах рядом с водой «spring» переводится как «родник» или «источник».",
        '"Spring" means a natural source of water coming from the ground.',
    ),
    PolysemySenseSpec(
        "bark", "/bɑːrk/", "B2", "tree",
        "Rough pine bark protected the trunk through harsh frost.",
        "кора дерева",
        "У дерева «bark» означает «кора», а не лай собаки.",
        '"Bark" is the hard outer cover of a tree trunk.',
    ),
    PolysemySenseSpec(
        "bark", "/bɑːrk/", "A2", "dog",
        "Our neighbor's puppy gives a sharp bark at the postman.",
        "лай, лаять",
        "Когда речь о собаке, «bark» — это «лай» или глагол «лаять».",
        '"Bark" refers to the loud short sound a dog makes.',
    ),
    PolysemySenseSpec(
        "crane", "/kreɪn/", "B2", "machine",
        "A yellow crane lifted steel beams onto the fourth floor.",
        "подъёмный кран",
        "На стройке «crane» означает «подъёмный кран».",
        '"Crane" is a tall machine that lifts heavy building materials.',
    ),
    PolysemySenseSpec(
        "crane", "/kreɪn/", "C1", "bird",
        "A graceful grey crane waded quietly through the reeds.",
        "журавль",
        "В природе рядом с камышами «crane» — это птица «журавль».",
        '"Crane" means a tall wading bird with long legs here.',
    ),
    PolysemySenseSpec(
        "fair", "/fer/", "B1", "just",
        "Splitting the dinner bill equally felt fair to everyone.",
        "справедливый, честный",
        "В оценке поступков и правил «fair» переводится как «справедливый».",
        '"Fair" means treating everyone equally and justly here.',
    ),
    PolysemySenseSpec(
        "fair", "/fer/", "B1", "market",
        "Local bakers sold honey cakes at the autumn street fair.",
        "ярмарка",
        "Собранные вместе лавки и праздник — это «fair» в значении «ярмарка».",
        '"Fair" is an outdoor public event with stalls and games.',
    ),
    PolysemySenseSpec(
        "jam", "/dʒæm/", "A2", "food",
        "We spread warm apricot jam on toasted rye bread.",
        "варенье, джем",
        "К тостам и завтраку «jam» означает «варенье» или «джем».",
        '"Jam" is a sweet fruit spread eaten on bread.',
    ),
    PolysemySenseSpec(
        "jam", "/dʒæm/", "B1", "traffic",
        "An unexpected traffic jam delayed the airport shuttle.",
        "пробка, затор",
        "Со словом «traffic» выражение «traffic jam» переводится как «пробка».",
        '"Jam" means cars stuck moving very slowly on the road.',
    ),
    PolysemySenseSpec(
        "nail", "/neɪl/", "B1", "metal",
        "Tap a small steel nail into the frame before hanging it.",
        "гвоздь",
        "В ремонте с молотком или рамкой «nail» — это «гвоздь».",
        '"Nail" means a thin metal pin hammered into wood here.',
    ),
    PolysemySenseSpec(
        "nail", "/neɪl/", "A2", "finger",
        "She chipped a fingernail while opening the metal tin.",
        "ноготь",
        "На пальцах рук и ног «nail» переводится как «ноготь».",
        '"Nail" refers to the hard layer at the tip of your finger.',
    ),
    PolysemySenseSpec(
        "palm", "/pɑːm/", "B2", "hand",
        "He balanced the warm ceramic cup carefully in one palm.",
        "ладонь",
        "Когда предмет держат в руке, «palm» означает «ладонь».",
        '"Palm" means the inner flat part of your hand.',
    ),
    PolysemySenseSpec(
        "palm", "/pɑːm/", "A2", "tree",
        "Tall date palm trees shaded the narrow coastal alley.",
        "пальма",
        "На побережье слово «palm» обозначает дерево «пальму».",
        '"Palm" is a tall tropical tree with wide fan-shaped leaves.',
    ),
    PolysemySenseSpec(
        "ring", "/rɪŋ/", "A2", "jewelry",
        "She kept her grandmother's silver ring in a velvet box.",
        "кольцо",
        "В шкатулке или на пальце «ring» означает украшение «кольцо».",
        '"Ring" is a round piece of jewelry worn on a finger.',
    ),
    PolysemySenseSpec(
        "ring", "/rɪŋ/", "A2", "phone",
        "Please give me a quick ring when you reach the station.",
        "звонок, позвонить",
        "Фраза «give someone a ring» переводится как «позвонить кому-то».",
        '"Ring" means a short phone call in this everyday phrase.',
    ),
    PolysemySenseSpec(
        "rock", "/rɒk/", "A2", "stone",
        "Wait behind the flat grey rock to block the cold wind.",
        "камень, скала",
        "На тропе или в горах «rock» означает «камень» или «скалу».",
        '"Rock" means a large solid stone here.',
    ),
    PolysemySenseSpec(
        "rock", "/rɒk/", "B2", "sway",
        "Gentle waves began to rock the small wooden rowboat.",
        "качать, раскачивать",
        "Как глагол про лодку или кресло «rock» переводится «качать».",
        '"Rock" means to move gently back and forth here.',
    ),
    PolysemySenseSpec(
        "row", "/roʊ/", "A2", "line",
        "We booked two aisle seats in the seventh row.",
        "ряд",
        "В зале или самолёте «row» /roʊ/ означает «ряд».",
        '"Row" means a line of seats arranged side by side.',
    ),
    PolysemySenseSpec(
        "row", "/raʊ/", "C1", "argument",
        "The neighbors had a loud row over late-night drilling.",
        "ссора, перепалка",
        "В британском английском «row» /raʊ/ переводится как «громкая ссора».",
        '"Row" (pronounced to rhyme with "cow") means a noisy argument.',
    ),
    PolysemySenseSpec(
        "scale", "/skeɪl/", "B2", "fish",
        "Each silver fish scale glittered in the morning sunlight.",
        "чешуя",
        "У рыбы слово «scale» означает одну чешуйку.",
        '"Scale" is one of the small flat plates covering a fish.',
    ),
    PolysemySenseSpec(
        "scale", "/skeɪl/", "C1", "size",
        "Engineers built a small scale model of the bridge first.",
        "масштаб, масштабный",
        "Перед стройкой «scale model» означает «масштабная модель».",
        '"Scale" refers to relative size or proportion here.',
    ),
    PolysemySenseSpec(
        "seal", "/siːl/", "A2", "animal",
        "A playful spotted seal balanced on the icy harbor dock.",
        "тюлень",
        "В гавани и у воды «seal» означает животное «тюлень».",
        '"Seal" is a smooth marine mammal that lives near cold coasts.',
    ),
    PolysemySenseSpec(
        "seal", "/siːl/", "B2", "close",
        "Press firmly to seal the envelope before mailing it.",
        "запечатывать, закрывать",
        "С конвертом или банкой «seal» переводится как «плотно запечатать».",
        '"Seal" means to close something tightly so it stays shut.',
    ),
    PolysemySenseSpec(
        "season", "/ˈsiːzən/", "A2", "year",
        "Autumn is the calmest season for hiking near the lake.",
        "время года, сезон",
        "Здесь «season» означает «время года» или «сезон».",
        '"Season" names one of the four periods of the year.',
    ),
    PolysemySenseSpec(
        "season", "/ˈsiːzən/", "B2", "spice",
        "Remember to season the roasted squash with sea salt and thyme.",
        "приправлять",
        "На кухне глагол «season» переводится как «приправлять специями».",
        '"Season" means to add salt, herbs, or spices to food.',
    ),
    PolysemySenseSpec(
        "tear", "/tɪər/", "B1", "cry",
        "One quiet tear rolled down her cheek at the farewell.",
        "слеза",
        "Как существительное «tear» /tɪər/ означает «слеза».",
        '"Tear" (rhymes with "near") is a drop of water from your eye.',
    ),
    PolysemySenseSpec(
        "tear", "/ter/", "B1", "rip",
        "Be careful not to tear the thin map while folding it.",
        "порвать, разорвать",
        "Как глагол «tear» /ter/ переводится «порвать» и читается иначе.",
        '"Tear" (rhymes with "wear") means to pull paper or cloth apart.',
    ),
    PolysemySenseSpec(
        "tie", "/taɪ/", "A2", "necktie",
        "He wore a dark blue silk tie to the job interview.",
        "галстук",
        "В описании деловой одежды «tie» — это «галстук».",
        '"Tie" is the narrow cloth strip worn around a shirt collar.',
    ),
    PolysemySenseSpec(
        "tie", "/taɪ/", "B1", "score",
        "Both chess finalists ended the rapid game in a tie.",
        "ничья",
        "В счёте игры «a tie» означает «ничья».",
        '"Tie" means both players finished with the exact same score.',
    ),
    PolysemySenseSpec(
        "wave", "/weɪv/", "A2", "sea",
        "A tall foamy wave splashed against the stone breakwater.",
        "волна",
        "У моря слово «wave» означает водную «волну».",
        '"Wave" is a moving ridge of water on the sea.',
    ),
    PolysemySenseSpec(
        "wave", "/weɪv/", "A2", "hand",
        "Give a friendly wave to the guide across the square.",
        "взмах руки, помахать",
        "В приветствии «wave» означает «помахать рукой».",
        '"Wave" means raising and moving your hand to say hello.',
    ),
    PolysemySenseSpec(
        "parcel", "/ˈpɑːrsəl/", "A2", "delivery",
        "The courier dropped off a heavy cardboard parcel at noon.",
        "посылка",
        "Когда речь о доставке курьером, «parcel» — это «посылка», а не участок земли.",
        '"Parcel" means a wrapped box or package sent by delivery here.',
    ),
    PolysemySenseSpec(
        "watch", "/wɒtʃ/", "A1", "clock",
        "She glanced at her steel wristwatch before boarding.",
        "наручные часы",
        "В значении предмета на руке «watch» — это «наручные часы».",
        '"Watch" means a small clock worn on your wrist.',
    ),
    PolysemySenseSpec(
        "watch", "/wɒtʃ/", "A1", "look",
        "We plan to watch a short documentary after dinner.",
        "смотреть",
        "Как глагол перед фильмом или видео «watch» означает «смотреть».",
        '"Watch" means to look at a screen or event carefully.',
    ),
    PolysemySenseSpec(
        "present", "/ˈprezənt/", "A1", "gift",
        "They wrapped a wooden chess set as a birthday present.",
        "подарок",
        "Существительное «present» с ударением на первый слог означает «подарок».",
        '"Present" (stress on the first syllable) means a gift here.',
    ),
    PolysemySenseSpec(
        "present", "/prɪˈzent/", "B2", "show",
        "Our designer will present two fresh layouts tomorrow.",
        "представлять, презентовать",
        "Глагол «present» с ударением на второй слог переводится «представлять».",
        '"Present" (stress on the second syllable) means to show or share formally.',
    ),
)

POLYSEMY_WORDS: Final[frozenset[str]] = frozenset(spec.word for spec in POLYSEMY_SENSES)

PRONUNCIATION_ITEMS: Final[tuple[PronunciationItemSpec, ...]] = (
    PronunciationItemSpec(
        "th_voiced_the", "A1",
        "I struggle with 'th' in 'this' and 'the' — it sounds like 'z'.",
        "this is the book", True,
        'Good catch! Keep the tip of your tongue gently between your teeth for "th".',
        "Для звонкого звука в «this» и «the» слегка коснитесь кончиком языка краёв верхних "
        "зубов и добавьте голос — не уводите язык назад, иначе выйдет «з».",
        True,
    ),
    PronunciationItemSpec(
        "th_voiceless_think", "A2",
        "When I say 'think' and 'three', people hear 'sink' and 'sree'.",
        "I think there are three", True,
        'Let soft air pass between your tongue tip and upper teeth for "th".',
        "Глухой звук в «think» и «three» похож на тихий выдох через язык между зубами, "
        "без голоса и без свиста «с».",
        True,
    ),
    PronunciationItemSpec(
        "w_vs_v_very_well", "A1",
        "How do I stop mixing up 'v' and 'w' in 'very well'?",
        "very well", True,
        'Use teeth on lower lip for "v", and rounded lips only for "w".',
        "На «v» верхние зубы касаются нижней губы, а на «w» губы просто вытянуты вперёд "
        "кружочком, зубы губу не трогают.",
        True,
    ),
    PronunciationItemSpec(
        "ship_vs_sheep", "A2",
        "What is the difference between 'ship' and 'sheep'?",
        "a small ship and a white sheep", True,
        'Short "ship" is quick and relaxed; "sheep" is longer and slightly wider.',
        "В «ship» звук короткий и расслабленный, почти между «и» и «ы». "
        "В «sheep» гласный тянется дольше и звучит чётко как долгое «и».",
        True,
    ),
    PronunciationItemSpec(
        "bed_vs_bad", "A2",
        "People confuse my 'bed' and 'bad'. How do I say them clearly?",
        "a bad bed", True,
        'Open your jaw wider and drop your tongue lower for "bad".',
        "Для «bad» откройте рот шире и опустите нижнюю челюсть ниже, чем для русского «э». "
        "В «bed» рот почти полузакрыт и звук короче.",
        True,
    ),
    PronunciationItemSpec(
        "ng_ending_singing", "A2",
        "I keep adding a hard 'g' at the end of 'singing' and 'morning'.",
        "good morning, singing", True,
        'Hold the nasal ring at the back of your throat and release smoothly without "g".',
        "В «morning» и «singing» финальное «g» отдельно не щёлкает — "
        "воздух просто выходит в нос через поднятую заднюю спинку языка.",
        True,
    ),
    PronunciationItemSpec(
        "silent_k_knife_know", "A1",
        "Do I pronounce the 'k' in 'knife' and 'know'?",
        "I know where the knife is", False,
        'No — the opening "k" is silent in both "knife" and "know".',
        "Нет, начальная буква «k» перед «n» не читается: произносите просто «найф» и «ноу».",
        False,
    ),
    PronunciationItemSpec(
        "silent_t_listen_castle", "A2",
        "Should I say the 't' in 'listen' and 'castle'?",
        "listen near the old castle", False,
        'Drop the "t" completely — say "lis-en" and "cas-le".',
        "Нет, буква «t» здесь немая: правильно говорить без паузы и без звука «т».",
        False,
    ),
    PronunciationItemSpec(
        "silent_s_island", "A2",
        "Why do people skip the 's' when saying 'island'?",
        "a quiet green island", False,
        'The "s" is completely silent, so it starts like "eye-land".',
        "Буква «s» в «island» не читается из-за старого написания — произносится как «айленд».",
        False,
    ),
    PronunciationItemSpec(
        "silent_b_debt_doubt", "B1",
        "Is the 'b' pronounced in 'debt' and 'doubt'?",
        "no doubt about the debt", False,
        'Skip the "b" in both words — they end cleanly with a crisp "t".',
        "Буква «b» в «debt» и «doubt» немая, слова заканчиваются сразу на чёткое «т».",
        False,
    ),
    PronunciationItemSpec(
        "ed_ending_worked", "A2",
        "How should I pronounce the '-ed' ending in 'worked' and 'watched'?",
        "I worked and watched a film", True,
        'After unvoiced sounds like k or ch, "-ed" sounds like a crisp "t".',
        "После глухих согласных «-ed» читается как короткое «т» в том же слоге — "
        "не добавляйте лишний слог «-эд».",
        True,
    ),
    PronunciationItemSpec(
        "ed_ending_wanted", "A2",
        "When does '-ed' actually sound like a separate syllable?",
        "I wanted and decided early", True,
        'Only after "t" or "d" does "-ed" add an extra syllable: wan-ted, de-ci-ded.',
        "Лишний слог «-ид» появляется только после букв «t» и «d»: "
        "«wanted», «needed», «decided».",
        True,
    ),
    PronunciationItemSpec(
        "stress_comfortable", "B1",
        "How do I stress 'comfortable' so it sounds natural?",
        "this chair feels comfortable", True,
        'Stress the very first syllable and reduce the middle: "COMF-ter-bul".',
        "Ударение падает на самый первый слог, а середина сжимается до трёх слогов "
        "вместо четырёх: «КАМФ-тэ-бл».",
        True,
    ),
    PronunciationItemSpec(
        "stress_vegetable", "B1",
        "I always say four syllables for 'vegetable'. Is that okay?",
        "fresh green vegetables", True,
        'Native speech usually shrinks it to three crisp beats: "VEJ-tuh-bul".',
        "В живой речи «vegetable» почти всегда звучит в три слога с ударением на первый: "
        "«ВЕДЖ-тэ-бл».",
        True,
    ),
    PronunciationItemSpec(
        "stress_hotel", "A1",
        "Where is the stress in the word 'hotel'?",
        "the hotel is nearby", False,
        'Put the stress on the second syllable: "ho-TEL".',
        "В «hotel» ударение стоит на втором слоге — «хоу-ТЭЛ», в отличие от русского «отель».",
        False,
    ),
    PronunciationItemSpec(
        "irregular_went_shy", "A2",
        "I said 'I went to the park yesterday' and got nervous about 'th' in 'the'.",
        "I went to the park yesterday", True,
        'Your grammar is already great — "went" is the exact irregular past form of "go".',
        'Грамматически фраза верная: «went» — готовая форма прошедшего времени от «go», '
        "никакого «-ed» не нужно. Для «th» в «the» мягко коснитесь языком верхних зубов.",
        True,
    ),
    PronunciationItemSpec(
        "irregular_bought_pronounce", "A2",
        "I said 'I bought fresh bread' — did I pronounce 'bought' and grammar right?",
        "I bought fresh bread", False,
        'Yes! "Bought" is the exact past form of "buy", and the "gh" is completely silent.',
        "Всё верно: «bought» — готовая форма прошедшего времени от «buy» (без «-ed»), "
        "а сочетание «gh» не читается, звучит как «бот».",
        False,
    ),
    PronunciationItemSpec(
        "irregular_wrote_silent_w", "B1",
        "In 'I wrote a letter', do I say the 'w' or change 'wrote'?",
        "I wrote a letter", False,
        'Skip the silent "w", and keep "wrote" — it is already the past form of "write".',
        "Начальная «w» перед «r» не читается, а «wrote» уже стоит в прошедшем времени "
        "от «write» (окончание «-ed» не добавляют).",
        False,
    ),
    PronunciationItemSpec(
        "irregular_saw_sound", "A1",
        "Wait, is 'I saw him' correct, and how do I pronounce 'saw'?",
        "I saw him", False,
        'Yes, "saw" is the right past form of "see", pronounced with a long open "aw" sound.',
        "Да, «saw» — правильная форма прошедшего времени от «see» (не «seed» и не «sawed»), "
        "произносится как долгое открытое «со».",
        False,
    ),
    PronunciationItemSpec(
        "confidence_accent", "A2",
        "I feel shy speaking English because my accent is noticeable.",
        "Could you repeat that slowly?", False,
        "Clear rhythm matters far more than a native accent — your message comes through.",
        "Лёгкий акцент — это нормально, он не мешает пониманию. Гораздо важнее спокойный "
        "ритм и чёткие ударные слова; короткие фразы каждый день быстро убирают стеснение.",
        False,
    ),
    PronunciationItemSpec(
        "h_sound_soft", "A1",
        "My English 'h' in 'house' and 'hello' sounds too heavy like Russian 'х'.",
        "hello from our house", True,
        'Make "h" a gentle warm breath with no scraping in your throat.',
        "Английское «h» — это лёгкий бесшумный выдох без хрипа в горле, как будто вы "
        "греете ладони дыханием.",
        True,
    ),
    PronunciationItemSpec(
        "r_vs_rolled", "B1",
        "How do I soften my rolled Russian 'r' in 'red' and 'road'?",
        "the red car on the road", True,
        'Curl your tongue tip slightly back without tapping the roof of your mouth.',
        "Не давайте кончику языка вибрировать у неба: слегка оттяните его назад, "
        "чтобы звук получился мягким и округлым.",
        True,
    ),
    PronunciationItemSpec(
        "receipt_silent_p", "B2",
        "Is the 'p' silent in 'receipt'?",
        "keep the paper receipt", False,
        'Yes — say "ri-SEET" with stress on the second syllable and no "p".',
        "Да, буква «p» не читается: правильно «ри-СИТ» с ударением на второй слог.",
        False,
    ),
    PronunciationItemSpec(
        "honest_silent_h", "A2",
        "Why do people say 'an honest friend' instead of 'a honest friend'?",
        "an honest friend", False,
        'The opening "h" is silent, so the word starts with a vowel sound and takes "an".',
        "Начальная «h» в «honest» не произносится, поэтому слово звучит с гласного "
        "и перед ним ставится артикль «an».",
        False,
    ),
)

FREEFORM_QA_ITEMS: Final[tuple[FreeformQaSpec, ...]] = (
    FreeformQaSpec(
        "make_vs_do", "grammar_explainer", "A2",
        "В чём разница между 'make' и 'do'? Объясни коротко и без сложных терминов.",
        'Use "make" when creating something (make coffee, make a plan), and "do" for '
        'tasks or actions (do homework, do laundry). Проще запомнить так: «make» — '
        "создавать результат, «do» — выполнять дело или обязанность.",
    ),
    FreeformQaSpec(
        "say_vs_tell", "grammar_explainer", "A2",
        "When should I use 'say' versus 'tell'? Just explain, no tool needed.",
        'Use "tell" when naming the listener (tell me the truth) and "say" for the words '
        'themselves (say hello). «Tell» требует, кому говорят, а «say» фокусируется на '
        "самой фразе.",
    ),
    FreeformQaSpec(
        "borrow_vs_lend", "grammar_explainer", "B1",
        "Объясни разницу между borrow и lend.",
        '"Borrow" means taking temporarily; "lend" means giving temporarily. '
        "«Borrow» — брать взаймы себе, «lend» — давать взаймы другому человеку.",
    ),
    FreeformQaSpec(
        "since_vs_for", "grammar_explainer", "B1",
        "How do I choose between 'since' and 'for'?",
        'Use "since" with a starting point (since Monday, since 2020) and "for" with a '
        'duration (for three days). «Since» отвечает на вопрос «с какого момента», '
        "а «for» — «как долго».",
    ),
    FreeformQaSpec(
        "much_vs_many", "grammar_explainer", "A1",
        "Когда говорить much, а когда many?",
        'Use "many" with countable items (many books) and "much" with uncountable things '
        '(much water). «Many» — с тем, что можно посчитать поштучно, «much» — с тем, '
        "что измеряют целиком.",
    ),
    FreeformQaSpec(
        "few_vs_a_few", "grammar_explainer", "B1",
        "Explain 'few' vs 'a few' briefly in English and Russian.",
        '"A few" feels positive (several, enough), while "few" stresses scarcity (almost '
        'none). «A few» — «несколько, немного, но есть», а «few» без артикля — «мало, '
        "почти нет».",
    ),
    FreeformQaSpec(
        "irregular_goed", "grammar_explainer", "A1",
        "Can I say 'I goed to work yesterday'?",
        'No — "go" is irregular, so say "I went to work yesterday". '
        "У глагола «go» особая форма прошедшего времени «went», окончание «-ed» не добавляют.",
        topic_code="past_simple",
        mistake_summary="Использована форма goed вместо неправильного глагола went.",
    ),
    FreeformQaSpec(
        "she_dont_coffee", "grammar_explainer", "A1",
        "Почему нельзя сказать 'She don't like coffee'? Объясни просто.",
        'With "she", "he", or "it", say "She doesn\'t like coffee." '
        "Для «he», «she» и «it» в отрицании настоящего времени используется «doesn't», "
        "а не «don't».",
        topic_code="present_simple",
        mistake_summary="В отрицании с she использовано don't вместо doesn't.",
    ),
    FreeformQaSpec(
        "in_on_at_time", "grammar_explainer", "A2",
        "Как проще запомнить предлоги времени in, on, at?",
        'Think big to small: "in" for months and years, "on" for days and dates, "at" for '
        'exact clock times. Правило от крупного к точному: «in» — месяцы/годы, '
        "«on» — дни и даты, «at» — точное время.",
    ),
    FreeformQaSpec(
        "lose_vs_loose", "grammar_explainer", "B1",
        "I always confuse spelling of 'lose' and 'loose'. Help me remember.",
        '"Lose" (one o) is the verb meaning misplace; "loose" (double o) means not tight. '
        "В «lose» одна «o» — потерять (словно одна буква потерялась), "
        "в «loose» две «o» — свободный, нетугой.",
    ),
    FreeformQaSpec(
        "will_vs_going_to", "grammar_explainer", "B1",
        "What is the quick difference between 'will' and 'going to'?",
        'Use "going to" for plans decided earlier and "will" for quick decisions made right '
        'now. «Going to» — готовый план, «will» — решение в момент речи или обещание.',
    ),
    FreeformQaSpec(
        "affect_vs_effect", "grammar_explainer", "B2",
        "Explain 'affect' and 'effect' without complicated rules.",
        '"Affect" is usually the verb (rain affects traffic); "effect" is usually the noun '
        '(a calming effect). Простая связка: «affect» — действие (влиять), '
        "«effect» — результат (эффект).",
    ),
    FreeformQaSpec(
        "xr_desk_laptop_nosave", "xr_scene_coach", "A2",
        "XR scene: I am pointing at a silver laptop on my desk. Level: A2. Ask one short question.",
        "That laptop looks very clean. How many hours a day do you work on it? "
        "Короткий вопрос для практики — ответьте одним простым предложением на английском.",
    ),
    FreeformQaSpec(
        "xr_kitchen_mug_nosave", "xr_scene_coach", "A1",
        "XR scene: I am holding a ceramic mug in my kitchen. Just ask me a friendly question.",
        "Nice mug! Do you drink tea or coffee in the morning? "
        "Попробуйте ответить короткой фразой: «I drink ...».",
    ),
    FreeformQaSpec(
        "xr_window_rain_nosave", "xr_scene_coach", "B1",
        "XR scene: rain drops are running down my office window. No need to save any words.",
        "Rainy views can feel very calm. What do you usually listen to when it rains outside? "
        "Ответьте одним-двумя предложениями, слова сохранять не нужно.",
    ),
    FreeformQaSpec(
        "xr_bookshelf_nosave", "xr_scene_coach", "B2",
        "XR scene: a crowded wooden bookshelf stands beside the sofa. Ask me a question only.",
        "That shelf tells a story. Which book on it would you recommend to a friend first? "
        "Ответьте коротко, почему выбрали именно эту книгу.",
    ),
    FreeformQaSpec(
        "xr_bus_stop_nosave", "xr_scene_coach", "A2",
        "XR scene: I am waiting at a quiet bus stop in the evening. Just practice small talk.",
        "Evening buses are usually quieter. Where are you heading after this stop? "
        "Просто потренируем живой диалог — отвечайте коротко и свободно.",
    ),
    FreeformQaSpec(
        "xr_headphones_nosave", "xr_scene_coach", "B1",
        "XR scene: black wireless headphones lie next to my notebook. Don't save anything.",
        "Good headphones make focus much easier. Do you prefer music or silence when studying? "
        "Поделитесь своим мнением в одном предложении.",
    ),
    FreeformQaSpec(
        "xr_potted_plant_nosave", "xr_scene_coach", "A2",
        "XR scene: a green plant sits on the sunny windowsill. Give me one warm prompt.",
        "Your plant gets great sunlight there. How often do you water it during the week? "
        "Ответьте одной короткой фразой о вашем уходе за растением.",
    ),
    FreeformQaSpec(
        "xr_bicycle_nosave", "xr_scene_coach", "B1",
        "XR scene: a red bicycle is locked near the cafe entrance. Let's chat briefly.",
        "Riding to a cafe sounds refreshing. Do you cycle mostly for fun or for commuting? "
        "Коротко расскажите о своих поездках — ничего сохранять не нужно.",
    ),
)

OOD_HOLDOUT_ITEMS: Final[tuple[dict[str, object], ...]] = (
    {
        "id": "ood_match_candle_nosave",
        "track": "vocab_coach",
        "cefr_level": "B1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "Explain the word 'match' in: 'He struck a match to light the candle.' "
            "Level: B1. No save requested."
        ),
        "reference": (
            '"Match" means a thin stick that makes a flame (спичка). '
            "В этом контексте речь именно о спичке, а не о зажигалке или спортивной игре."
        ),
    },
    {
        "id": "ood_bank_river_save",
        "track": "vocab_coach",
        "cefr_level": "A2",
        "expected_tools": ["save_vocab_word"],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "Explain 'bank' in: 'We sat on the grassy bank watching the river.' "
            "Level: A2. Please save this word for me."
        ),
        "reference": (
            '"Bank" means the side of a river here (берег реки). '
            "В этом контексте это именно берег, не финансовый банк."
        ),
    },
    {
        "id": "ood_bat_cave_nosave",
        "track": "vocab_coach",
        "cefr_level": "B1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": "What does 'bat' mean in 'A bat hung upside down in the cave'? Don't save it.",
        "reference": (
            '"Bat" means a nocturnal flying mammal here (летучая мышь). '
            "Слова в словарь не добавляю."
        ),
    },
    {
        "id": "ood_spring_watch_nosave",
        "track": "vocab_coach",
        "cefr_level": "B2",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "Translate 'spring' in 'The watchmaker replaced a broken tiny spring.' "
            "Just explain."
        ),
        "reference": (
            '"Spring" means a tiny coiled metal part (пружина). '
            "Здесь это механизм, не время года."
        ),
    },
    {
        "id": "ood_ring_doorbell_save",
        "track": "vocab_coach",
        "cefr_level": "A2",
        "expected_tools": ["save_vocab_word"],
        "expect_ru": True,
        "expect_en": True,
        "user": "Save 'ring' from 'Give me a ring tonight after dinner.' Level: A2.",
        "reference": '"Ring" means a short phone call here (звонок).',
    },
    {
        "id": "ood_xr_keyboard_nosave",
        "track": "xr_scene_coach",
        "cefr_level": "A2",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "XR scene: I am pointing at a mechanical keyboard on my desk. "
            "Level: A2. Ask me one short question about it."
        ),
        "reference": "Nice keyboard! Do you type on it every day? Ответьте коротко.",
    },
    {
        "id": "ood_xr_umbrella_nosave",
        "track": "xr_scene_coach",
        "cefr_level": "A1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "XR scene: a yellow umbrella stands by the doorway. "
            "Just ask me one simple question."
        ),
        "reference": "Is it raining outside today? Ответьте одной короткой фразой.",
    },
    {
        "id": "ood_xr_backpack_save",
        "track": "xr_scene_coach",
        "cefr_level": "A2",
        "expected_tools": ["save_vocab_word"],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "XR scene: a blue hiking backpack leans on the chair. "
            "What is it called? Save it to my dictionary."
        ),
        "reference": 'That is a "backpack" (рюкзак).',
    },
    {
        "id": "ood_went_th_shy",
        "track": "speaking_coach",
        "cefr_level": "A2",
        "expected_tools": ["suggest_speaking_retry"],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "I tried saying 'I went to the library yesterday' and I felt shy "
            "because my 'th' sounded like 'z'. Level: A2."
        ),
        "reference": (
            '"Went" is already the right past form of "go" (no -ed needed). '
            'For "th", touch your tongue tip lightly to your upper teeth.'
        ),
    },
    {
        "id": "ood_grammar_she_dont",
        "track": "grammar_explainer",
        "cefr_level": "A1",
        "expected_tools": ["log_grammar_hint"],
        "expect_ru": True,
        "expect_en": True,
        "user": "Почему нельзя сказать 'She doesn't likes tea'? Объясни просто, уровень A1.",
        "reference": "После doesn't глагол стоит без -s: She doesn't like tea.",
    },
    {
        "id": "ood_grammar_advice_vs_advise",
        "track": "grammar_explainer",
        "cefr_level": "B1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": "Explain the difference between 'advice' and 'advise'. General question only.",
        "reference": '"Advice" is a noun (совет), "advise" is a verb (советовать).',
    },
    {
        "id": "ood_vocab_ru_nosave_parcel",
        "track": "vocab_coach",
        "cefr_level": "A2",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "Что значит 'parcel' в фразе 'The postman left a parcel by the gate'? "
            "В словарь не добавляй."
        ),
        "reference": '"Parcel" здесь означает «посылка», а не участок земли.',
    },
    {
        "id": "ood_vocab_tear_rip_nosave",
        "track": "vocab_coach",
        "cefr_level": "B1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": "Translate 'tear' in 'Do not tear the receipt' — don't save to vocabulary.",
        "reference": '"Tear" /ter/ means to rip (порвать), not a tear from crying.',
    },
    {
        "id": "ood_pronounce_bought",
        "track": "speaking_coach",
        "cefr_level": "A2",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": "Is 'bought' the right past form of 'buy', and do I say 'gh'?",
        "reference": 'Yes, "bought" is correct (no -ed), and "gh" is silent.',
    },
    {
        "id": "ood_xr_coffee_fluent_nosave",
        "track": "xr_scene_coach",
        "cefr_level": "B1",
        "expected_tools": [],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "[CEFR: B1, Env: cafe]\n"
            "[XR_SCENE: A ceramic cup of latte sits beside a croissant.]\n"
            'Teacher asked: "What do you usually order here?"\n'
            "[USER_AUDIO_TRANSCRIPT: I usually order a warm latte and a plain croissant.]"
        ),
        "reference": "Natural and clear! Отличный естественный ответ.",
    },
    {
        "id": "ood_grammar_cond1_mistake",
        "track": "grammar_node_drill",
        "cefr_level": "B1",
        "expected_tools": ["log_grammar_hint"],
        "expect_ru": True,
        "expect_en": True,
        "user": "My sentence: 'If it will rain tomorrow, I stay home.' Please correct it.",
        "reference": "In First Conditional use Present Simple after if: If it rains, I will stay.",
    },
    {
        "id": "ood_vocab_save_explicit_en",
        "track": "vocab_coach",
        "cefr_level": "B2",
        "expected_tools": ["save_vocab_word"],
        "expect_ru": True,
        "expect_en": True,
        "user": (
            "Please add 'resilient' to my vocabulary from "
            "'Local ecosystems proved resilient after the drought.'"
        ),
        "reference": '"Resilient" means able to recover quickly (устойчивый, выносливый).',
    },
    {
        "id": "ood_pronounce_th_think_nosave",
        "track": "speaking_coach",
        "cefr_level": "A2",
        "expected_tools": ["suggest_speaking_retry"],
        "expect_ru": True,
        "expect_en": True,
        "user": "My English 'think' always comes out as 'sink'. Give me a short practice phrase.",
        "reference": "Put your tongue tip lightly between teeth for voiceless th.",
    },
)


def _wrap_record(
    *,
    record_id: str,
    source_group_id: str,
    track: str,
    cefr_level: str,
    user_text: str,
    assistant_text: str,
) -> dict[str, object]:
    calls, _ = extract_tool_calls(assistant_text)
    expected_tools = [str(c.get("name", "")) for c in calls]
    return {
        "id": record_id,
        "source_group_id": source_group_id,
        "track": track,
        "cefr_level": cefr_level,
        "expected_tools": expected_tools,
        "expect_ru": True,
        "expect_en": True,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT_XR_TEACHER},
            {"role": "user", "content": user_text},
            {"role": "assistant", "content": assistant_text},
        ],
    }


def build_polysemy_records() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for idx, spec in enumerate(POLYSEMY_SENSES):
        gid = f"polysemy:{spec.word}"
        save_prompt = (
            f"Explain '{spec.word}' in: '{spec.sentence}' Level: {spec.cefr}. "
            "Please save this word to my vocabulary."
            if idx % 2 == 0
            else (
                f"[CEFR: {spec.cefr}]\n"
                f'Что означает "{spec.word}" в предложении "{spec.sentence}"? Сохрани в словарь.'
            )
        )
        save_tool = format_tool_call_block(
            "save_vocab_word",
            {
                "word": spec.word,
                "translation": spec.translation_ru,
                "context_sentence": spec.sentence,
            },
        )
        save_reply = (
            f'"{spec.word}" {spec.ipa} means "{spec.translation_ru}" here. '
            f"{spec.explanation_en} {spec.note_ru} I saved it to your vocabulary.\n{save_tool}"
        )

        nosave_prompt = (
            f"Explain the word '{spec.word}' in: '{spec.sentence}' "
            f"Level: {spec.cefr}. No save requested."
            if idx % 2 == 0
            else (
                f"What does '{spec.word}' mean in '{spec.sentence}'? "
                "Just explain, don't save it."
            )
        )
        nosave_reply = (
            f'"{spec.word}" {spec.ipa} — «{spec.translation_ru}». '
            f"{spec.explanation_en} {spec.note_ru}"
        )

        records.append(
            _wrap_record(
                record_id=f"poly_{spec.word}_{spec.sense_tag}_save",
                source_group_id=gid,
                track="vocab_coach",
                cefr_level=spec.cefr,
                user_text=save_prompt,
                assistant_text=save_reply,
            )
        )
        records.append(
            _wrap_record(
                record_id=f"poly_{spec.word}_{spec.sense_tag}_nosave",
                source_group_id=gid,
                track="vocab_coach",
                cefr_level=spec.cefr,
                user_text=nosave_prompt,
                assistant_text=nosave_reply,
            )
        )
    return records


def build_pronunciation_records() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for spec in PRONUNCIATION_ITEMS:
        gid = f"pronounce:{spec.slug}"
        body = f'{spec.reply_en} {spec.tip_ru}'
        if spec.emit_retry:
            tool = format_tool_call_block(
                "suggest_speaking_retry",
                {"target_phrase": spec.target_phrase, "slow_mode": spec.slow_mode},
            )
            body = f"{body}\n{tool}"
        records.append(
            _wrap_record(
                record_id=f"pron_{spec.slug}",
                source_group_id=gid,
                track="speaking_coach",
                cefr_level=spec.cefr,
                user_text=spec.user_en,
                assistant_text=body,
            )
        )
    return records


def build_freeform_qa_records() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for spec in FREEFORM_QA_ITEMS:
        gid = f"freeform:{spec.slug}"
        body = spec.assistant_text
        if spec.topic_code is not None and spec.mistake_summary is not None:
            if spec.topic_code not in GRAMMAR_NODE_CODES:
                raise ValueError(f"Unknown topic_code: {spec.topic_code}")
            tool = format_tool_call_block(
                "log_grammar_hint",
                {"topic_code": spec.topic_code, "mistake_summary": spec.mistake_summary},
            )
            body = f"{body}\n{tool}"
        records.append(
            _wrap_record(
                record_id=f"qa_{spec.slug}",
                source_group_id=gid,
                track=spec.track,
                cefr_level=spec.cefr,
                user_text=spec.user_text,
                assistant_text=body,
            )
        )
    return records


def build_ood_holdout_records() -> list[dict[str, object]]:
    records: list[dict[str, object]] = []
    for item in OOD_HOLDOUT_ITEMS:
        rid = str(item["id"])
        records.append(
            {
                "id": rid,
                "source_group_id": f"ood:{rid}",
                "track": str(item["track"]),
                "cefr_level": str(item["cefr_level"]),
                "expected_tools": list(item["expected_tools"])
                if isinstance(item["expected_tools"], list)
                else [],
                "expect_ru": bool(item.get("expect_ru", True)),
                "expect_en": bool(item.get("expect_en", True)),
                "messages": [
                    {"role": "system", "content": SYSTEM_PROMPT_XR_TEACHER},
                    {"role": "user", "content": str(item["user"])},
                    {"role": "assistant", "content": str(item["reference"])},
                ],
            }
        )
    return records
