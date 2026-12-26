from dataclasses import dataclass
from typing import Final


@dataclass(frozen=True, slots=True)
class XrObjectItem:
    env: str
    word: str
    translation: str
    ipa: str
    scene_desc: str
    a1_question: str
    a1_reply: str
    a1_slip: str
    a1_target: str
    a1_tip_ru: str
    b1_question: str
    b1_reply: str
    b1_slip: str
    b1_target: str
    b1_tip_ru: str
    c1_question: str
    c1_reply: str
    c1_slip: str
    c1_target: str
    c1_tip_ru: str


@dataclass(frozen=True, slots=True)
class GrammarNodeDrillSpec:
    code: str
    cefr: str
    rule_ru: str
    example_one: str
    example_two: str
    prompt_en: str
    mistake_en: str
    correction_en: str
    mistake_summary_ru: str
    tip_ru: str


XR_OBJECT_ITEMS: Final[tuple[XrObjectItem, ...]] = (
    XrObjectItem(
        env="kitchen",
        word="kettle",
        translation="чайник",
        ipa="/ˈkɛtəl/",
        scene_desc="A steel kettle is steaming on the kitchen counter next to two ceramic mugs.",
        a1_question="Look at the counter. What is hot right now?",
        a1_reply="The kettle is hot.",
        a1_slip="Kettle is hot now.",
        a1_target="The kettle is hot now.",
        a1_tip_ru="Перед конкретным предметом перед вами нужен артикль the.",
        b1_question="The kettle has just boiled. How do you usually make tea at home?",
        b1_reply="I pour hot water into a mug and add a slice of lemon.",
        b1_slip="I am pouring hot water every morning for tea.",
        b1_target="I pour hot water into my mug every morning.",
        b1_tip_ru="Для привычек используем простое настоящее время без -ing.",
        c1_question=(
            "Notice the kettle boiling in the background. How has modern kitchen "
            "automation altered everyday domestic routines?"
        ),
        c1_reply=(
            "Smart appliances shave minutes off morning chores, though they rarely "
            "replace the quiet ritual of brewing tea by hand."
        ),
        c1_slip="Smart appliances has altered how people make their tea.",
        c1_target="Smart appliances have altered how people make their tea.",
        c1_tip_ru="С подлежащим во множественном числе appliances нужен глагол have.",
    ),
    XrObjectItem(
        env="kitchen",
        word="cutting board",
        translation="разделочная доска",
        ipa="/ˈkʌtɪŋ bɔːrd/",
        scene_desc=(
            "A wooden cutting board with fresh tomatoes and a chef knife rests on the table."
        ),
        a1_question="What is on the wooden cutting board?",
        a1_reply="Red tomatoes are on the board.",
        a1_slip="Tomatoes is on board.",
        a1_target="The tomatoes are on the board.",
        a1_tip_ru="Слово tomatoes во множественном числе требует глагол are.",
        b1_question="You see fresh tomatoes on the cutting board. What dish would you cook?",
        b1_reply="I would chop the tomatoes and make a fresh salad with olive oil.",
        b1_slip="I will chop them if I had olive oil.",
        b1_target="I would chop them if I had olive oil.",
        b1_tip_ru="В условном предложении с if + Past Simple во второй части ставим would.",
        c1_question=(
            "Looking at that wooden cutting board, why do many chefs prefer wood over "
            "plastic surfaces despite stricter sanitation debates?"
        ),
        c1_reply=(
            "Hardwood preserves knife edges far better and naturally limits deep grooves "
            "where bacteria might linger."
        ),
        c1_slip="Hardwood preserve knife edge much better than plastic.",
        c1_target="Hardwood preserves knife edges much better than plastic.",
        c1_tip_ru="Неисчисляемое hardwood согласуется с глаголом в единственном числе: preserves.",
    ),
    XrObjectItem(
        env="coffee_shop",
        word="pastry",
        translation="выпечка",
        ipa="/ˈpeɪstɹi/",
        scene_desc="A glass display case in a cosy coffee shop is filled with warm pastries.",
        a1_question="Look inside the glass case. Would you like coffee or a pastry?",
        a1_reply="I would like a pastry, please.",
        a1_slip="I want pastry please.",
        a1_target="I would like a pastry, please.",
        a1_tip_ru="В кафе вежливее сказать I would like и добавить артикль a перед pastry.",
        b1_question="The barista asks if you want a fresh pastry heated up. How do you answer?",
        b1_reply="Yes, please warm it up, and could I have it to go?",
        b1_slip="Yes, warm up it and give me with myself.",
        b1_target="Yes, please warm it up to go.",
        b1_tip_ru=(
            "Местоимение it ставится внутри фразового глагола: warm it up; «с собой» — to go."
        ),
        c1_question=(
            "Artisan bakeries charge a premium for laminated pastry. What makes consumers "
            "willing to pay extra for craft coffee culture?"
        ),
        c1_reply=(
            "People pay as much for the sensory atmosphere and dependable quality as for "
            "the ingredients themselves."
        ),
        c1_slip="Consumers are willing pay extra for dependable quality.",
        c1_target="Consumers are willing to pay extra for dependable quality.",
        c1_tip_ru="После конструкции be willing всегда ставится частица to перед глаголом.",
    ),
    XrObjectItem(
        env="coffee_shop",
        word="receipt",
        translation="чек",
        ipa="/ɹɪˈsiːt/",
        scene_desc="A cashier hands a printed paper receipt across the coffee counter.",
        a1_question="Do you need your paper receipt?",
        a1_reply="No, thank you. I do not need it.",
        a1_slip="No thanks, I no need receipt.",
        a1_target="No, thank you. I do not need a receipt.",
        a1_tip_ru="Для отрицания действия в настоящем времени нужен вспомогательный глагол do not.",
        b1_question="You paid by card and noticed a double charge on the receipt. What do you say?",
        b1_reply="Excuse me, I think I was charged twice on this receipt.",
        b1_slip="Excuse me, I think I charged twice on receipt.",
        b1_target="Excuse me, I think I was charged twice on this receipt.",
        b1_tip_ru="Здесь нужен страдательный залог: с меня списали — I was charged.",
        c1_question=(
            "Notice the silent letter p in receipt. How do digital receipts reshape retail "
            "analytics and customer privacy?"
        ),
        c1_reply=(
            "Digital receipts cut paper waste dramatically, yet they also let merchants "
            "link in-store purchases directly to personal profiles."
        ),
        c1_slip="Digital receipts let merchants to link purchases to profiles.",
        c1_target="Digital receipts let merchants link purchases to personal profiles.",
        c1_tip_ru="После глагола let инфинитив употребляется без частицы to.",
    ),
    XrObjectItem(
        env="airport",
        word="boarding pass",
        translation="посадочный талон",
        ipa="/ˈbɔɹdɪŋ ˌpæs/",
        scene_desc="An airline gate agent scans a mobile boarding pass near Gate 14.",
        a1_question="You are at the gate. What do you show the agent?",
        a1_reply="I show my boarding pass.",
        a1_slip="I am show my boarding pass.",
        a1_target="I show my boarding pass.",
        a1_tip_ru="Не ставьте am перед обычным глаголом в начальной форме: просто I show.",
        b1_question="Your gate changed after you printed your boarding pass. What do you ask?",
        b1_reply="Could you tell me which gate my flight is departing from now?",
        b1_slip="Could you tell me which gate is departing my flight?",
        b1_target="Could you tell me which gate my flight is departing from?",
        b1_tip_ru="В косвенном вопросе после Could you tell me сохраняем прямой порядок слов.",
        c1_question=(
            "Biometric gates are gradually replacing the paper boarding pass. What trade-offs "
            "arise between throughput and passenger autonomy?"
        ),
        c1_reply=(
            "Facial verification speeds up boarding lines, provided passengers retain an "
            "unpenalized opt-out path."
        ),
        c1_slip="Facial verification speeds up lines provided passengers retained opt-out.",
        c1_target="Facial verification speeds up lines, provided passengers retain an opt-out.",
        c1_tip_ru="После provided в общем условии используем настоящее время retain.",
    ),
    XrObjectItem(
        env="airport",
        word="luggage",
        translation="багаж",
        ipa="/ˈlɐɡəd͡ʒ/",
        scene_desc="Suitcases move along a baggage claim conveyor belt in an airport terminal.",
        a1_question="Look at the belt. Where is your luggage?",
        a1_reply="My blue luggage is right there.",
        a1_slip="My luggages are over there.",
        a1_target="My luggage is over there.",
        a1_tip_ru="Слово luggage неисчисляемое — без -s и с глаголом is.",
        b1_question="Your luggage did not arrive on the belt. How do you report it at the desk?",
        b1_reply="My suitcase did not come out on the belt. Can I file a report?",
        b1_slip="My suitcase has not arrived yesterday on the belt.",
        b1_target="My suitcase did not arrive on the belt.",
        b1_tip_ru="С указанием прошлого события или завершённого факта рейса лучше Past Simple.",
        c1_question=(
            "Airlines increasingly unbundle checked luggage from base fares. Does that pricing "
            "model benefit light travelers or obscure the true cost of flying?"
        ),
        c1_reply=(
            "It rewards minimalists on paper, yet drip pricing frequently leaves families "
            "paying more than legacy inclusive tickets."
        ),
        c1_slip="Drip pricing frequently leave families paying more.",
        c1_target="Drip pricing frequently leaves families paying more.",
        c1_tip_ru="Подлежащее drip pricing в единственном числе требует окончание -s: leaves.",
    ),
    XrObjectItem(
        env="office",
        word="deadline",
        translation="крайний срок",
        ipa="/ˈdɛdˌlaɪn/",
        scene_desc="A shared project timeline on a wall monitor highlights a red Friday deadline.",
        a1_question="Look at the board. When is the deadline?",
        a1_reply="The deadline is on Friday.",
        a1_slip="Deadline is in Friday.",
        a1_target="The deadline is on Friday.",
        a1_tip_ru="С днями недели всегда используем предлог on: on Friday.",
        b1_question="The client moved the deadline up by two days. How do you tell your team?",
        b1_reply="We need to reprioritize our tasks because the deadline was moved up.",
        b1_slip="We must to finish earlier because deadline moved.",
        b1_target="We need to finish earlier because the deadline was moved up.",
        b1_tip_ru="После must не ставится to; в связке need to инфинитив корректен.",
        c1_question=(
            "Tight deadlines can sharpen focus, yet chronic urgency erodes quality. Where "
            "should engineering leads draw the line?"
        ),
        c1_reply=(
            "Sustainable teams protect scope flexibility so that a fixed deadline never "
            "forces silent compromises on reliability."
        ),
        c1_slip="A fixed deadline should never force compromises to reliability.",
        c1_target="A fixed deadline should never force compromises on reliability.",
        c1_tip_ru=(
            "С существительным compromise устойчивый предлог — on: compromises on reliability."
        ),
    ),
    XrObjectItem(
        env="office",
        word="whiteboard",
        translation="маркерная доска",
        ipa="/ˈwaɪtbɔːrd/",
        scene_desc=(
            "A glass whiteboard is covered with flow diagrams and colour-coded sticky notes."
        ),
        a1_question="Look at the meeting room. What is on the whiteboard?",
        a1_reply="There are notes on the whiteboard.",
        a1_slip="There is many notes on whiteboard.",
        a1_target="There are many notes on the whiteboard.",
        a1_tip_ru="С множественным числом notes используем конструкцию there are.",
        b1_question=(
            "A colleague is sketching an architecture flow on the whiteboard. Ask a question."
        ),
        b1_reply="Could you walk us through how the payment step connects to the database?",
        b1_slip="Can you explain me how payment connect to database?",
        b1_target="Could you explain to me how the payment step connects to the database?",
        b1_tip_ru="Глагол explain требует предлог to перед человеком: explain to me.",
        c1_question=(
            "Why do distributed teams still recreate a physical whiteboard digitally during "
            "early system design sessions?"
        ),
        c1_reply=(
            "Spatial layout surfaces hidden dependencies far faster than linear text "
            "documents ever manage to."
        ),
        c1_slip="Spatial layout surfaces dependencies much more faster than text.",
        c1_target="Spatial layout surfaces dependencies far faster than text.",
        c1_tip_ru="Не удваивайте сравнительную степень: просто faster или far faster.",
    ),
    XrObjectItem(
        env="street",
        word="crosswalk",
        translation="пешеходный переход",
        ipa="/ˈkɹɔːswɔːk/",
        scene_desc=(
            "A busy city intersection shows a white-striped crosswalk and a green walk signal."
        ),
        a1_question="The light is green. Where should we cross the street?",
        a1_reply="We should cross at the crosswalk.",
        a1_slip="We should to cross on crosswalk.",
        a1_target="We should cross at the crosswalk.",
        a1_tip_ru="После модального глагола should частица to не нужна.",
        b1_question="A tourist asks how to reach the metro from this crosswalk. Give directions.",
        b1_reply="Cross the street here, turn left at the corner, and walk two blocks straight.",
        b1_slip="Cross street, turn on left and go two blocks direct.",
        b1_target="Cross the street, turn left at the corner, and walk two blocks straight.",
        b1_tip_ru="«Налево» — turn left (без on), «прямо» — straight ahead.",
        c1_question=(
            "Raised crosswalks and narrower lanes are becoming common urban interventions. "
            "Why do physical cues outperform posted speed signs?"
        ),
        c1_reply=(
            "Drivers intuitively slow down when street geometry feels tight, whereas "
            "wide asphalt invites speeding regardless of signage."
        ),
        c1_slip="Wide asphalt invites speed regardless from signage.",
        c1_target="Wide asphalt invites speeding regardless of signage.",
        c1_tip_ru="Устойчивое сочетание — regardless of (не regardless from).",
    ),
    XrObjectItem(
        env="street",
        word="scaffolding",
        translation="строительные леса",
        ipa="/ˈskæfəldɪŋ/",
        scene_desc="Metal scaffolding wraps around a historic stone facade under renovation.",
        a1_question="Look up at the old building. Why is there metal around it?",
        a1_reply="Workers are fixing the building.",
        a1_slip="Workers fixing old building now.",
        a1_target="Workers are fixing the old building now.",
        a1_tip_ru="Для действия прямо сейчас нужен глагол be + -ing: are fixing.",
        b1_question="The sidewalk is blocked by scaffolding. What should we do?",
        b1_reply="Let us cross to the other side so we can walk around the scaffolding safely.",
        b1_slip="Let us crossing to other side of street.",
        b1_target="Let us cross to the other side of the street.",
        b1_tip_ru="После Let us (Let's) всегда идёт начальная форма глагола: cross.",
        c1_question=(
            "Preserving heritage facades behind scaffolding is costly. When is adaptive reuse "
            "preferable to full demolition and rebuild?"
        ),
        c1_reply=(
            "Adaptive reuse retains embodied carbon and civic memory whenever the underlying "
            "structure remains sound enough to retrofit."
        ),
        c1_slip="Adaptive reuse retain embodied carbon whenever structure remain sound.",
        c1_target="Adaptive reuse retains embodied carbon whenever the structure remains sound.",
        c1_tip_ru="Оба подлежащих в единственном числе требуют окончание -s: retains и remains.",
    ),
    XrObjectItem(
        env="park",
        word="bench",
        translation="скамейка",
        ipa="/bɛntʃ/",
        scene_desc="A quiet wooden bench sits beneath tall maple trees beside a gravel path.",
        a1_question="It is sunny in the park. Where can we sit?",
        a1_reply="We can sit on that wooden bench.",
        a1_slip="We can sit in that bench.",
        a1_target="We can sit on that bench.",
        a1_tip_ru="На скамейке — предлог on: sit on a bench.",
        b1_question="Someone left a scarf on the park bench. What would you do?",
        b1_reply="I would hang it neatly on the back of the bench so the owner can spot it.",
        b1_slip="I would hang it so owner could spotted it.",
        b1_target="I would hang it so the owner can spot it.",
        b1_tip_ru="После модальных can/could глагол всегда стоит в начальной форме: spot.",
        c1_question=(
            "Urban planners often treat a simple park bench as critical infrastructure. "
            "How does accessible seating change who feels welcome in public space?"
        ),
        c1_reply=(
            "Reliable places to pause allow older adults and caregivers to navigate the "
            "city independently rather than staying indoors."
        ),
        c1_slip="Reliable seating allow older adults navigating city independently.",
        c1_target="Reliable seating allows older adults to navigate the city independently.",
        c1_tip_ru=(
            "После allow someone используется инфинитив с to: allows older adults to navigate."
        ),
    ),
    XrObjectItem(
        env="park",
        word="fountain",
        translation="фонтан",
        ipa="/ˈfaʊntən/",
        scene_desc="Water arcs gracefully from a stone fountain at the centre of the park square.",
        a1_question="What do you hear in the middle of the square?",
        a1_reply="I hear water from the fountain.",
        a1_slip="I am hearing water in fountain.",
        a1_target="I hear water from the fountain.",
        a1_tip_ru="Глагол восприятия hear обычно используется в Present Simple, а не с -ing.",
        b1_question=(
            "You agreed to meet a friend by the fountain, but they are late. Send a message."
        ),
        b1_reply="I have been waiting by the main fountain for ten minutes. Are you close?",
        b1_slip="I wait by fountain since ten minutes.",
        b1_target="I have been waiting by the fountain for ten minutes.",
        b1_tip_ru="Для длительности до настоящего момента используем for ten minutes и Perfect.",
        c1_question=(
            "Public fountains cool microclimates during heatwaves. Should cities prioritize "
            "functional water features over purely ornamental monuments?"
        ),
        c1_reply=(
            "Dual-purpose designs that offer shade, mist, and drinking stations deliver "
            "tangible resilience without sacrificing civic beauty."
        ),
        c1_slip="Dual-purpose designs delivers resilience without to sacrifice beauty.",
        c1_target="Dual-purpose designs deliver resilience without sacrificing beauty.",
        c1_tip_ru="После предлога without глагол ставится с окончанием -ing: without sacrificing.",
    ),
    XrObjectItem(
        env="grocery_store",
        word="aisle",
        translation="проход между полками",
        ipa="/aɪl/",
        scene_desc="Brightly lit supermarket shelves line Aisle 5 with pasta, rice, and sauces.",
        a1_question="We need pasta. Which aisle are we in?",
        a1_reply="We are in aisle five.",
        a1_slip="We in aisle five now.",
        a1_target="We are in aisle five now.",
        a1_tip_ru="В английском предложении нельзя опускать глагол-связку are.",
        b1_question="You cannot find olive oil in this aisle. Ask a store clerk politely.",
        b1_reply="Excuse me, could you tell me which aisle the olive oil is in?",
        b1_slip="Excuse me, where is staying the olive oil?",
        b1_target="Excuse me, which aisle is the olive oil in?",
        b1_tip_ru="Для расположения товаров не используют stay — просто is in.",
        c1_question=(
            "Supermarkets place staple foods in distant aisles to extend dwell time. "
            "Does subtle choice architecture cross an ethical boundary?"
        ),
        c1_reply=(
            "Layout nudges are standard retail practice, yet pairing them with opaque "
            "unit pricing makes informed comparison unnecessarily difficult."
        ),
        c1_slip="Opaque pricing make informed comparison unnecessary difficult.",
        c1_target="Opaque pricing makes informed comparison unnecessarily difficult.",
        c1_tip_ru="Перед прилагательным difficult нужно наречие unnecessarily.",
    ),
    XrObjectItem(
        env="grocery_store",
        word="checkout",
        translation="касса",
        ipa="/ˈtʃɛkaʊt/",
        scene_desc=(
            "A self-checkout kiosk displays a shopping list and a contactless card terminal."
        ),
        a1_question="Our basket is full. Where do we pay?",
        a1_reply="We pay at the checkout.",
        a1_slip="We paying in checkout.",
        a1_target="We pay at the checkout.",
        a1_tip_ru="У кассы — предлог at: at the checkout.",
        b1_question="The self-checkout scanner did not read the barcode. Ask for assistance.",
        b1_reply="Hi, this item will not scan properly. Could you help me enter it?",
        b1_slip="Hi, this item does not scanning. Help me please.",
        b1_target="Hi, this item is not scanning. Could you help me?",
        b1_tip_ru="С формой на -ing используется is not, а не does not.",
        c1_question=(
            "Self-checkout lanes shifted scanning labour onto shoppers. Why are some chains "
            "now scaling them back?"
        ),
        c1_reply=(
            "Higher inventory shrinkage and customer frustration over frequent weight "
            "alerts often offset the projected staffing savings."
        ),
        c1_slip="Higher shrinkage often offsets the savings which was projected.",
        c1_target="Higher shrinkage often offsets the savings that were projected.",
        c1_tip_ru="Слово savings употребляется во множественном числе, поэтому were projected.",
    ),
    XrObjectItem(
        env="gym",
        word="dumbbell",
        translation="гантель",
        ipa="/ˈdʌmbɛl/",
        scene_desc="Rows of rubber dumbbells sit neatly on a rack beside a gym mirror.",
        a1_question="Look at the rack. What do people lift here?",
        a1_reply="People lift heavy dumbbells.",
        a1_slip="Peoples lift dumbbell.",
        a1_target="People lift dumbbells.",
        a1_tip_ru="Слово people уже во множественном числе, окончание -s не нужно.",
        b1_question="You want to use a pair of dumbbells next to another member. Ask politely.",
        b1_reply="Excuse me, are you still using these dumbbells, or may I take them?",
        b1_slip="Excuse me, do you still use this dumbbells?",
        b1_target="Excuse me, are you still using these dumbbells?",
        b1_tip_ru="С множественным числом dumbbells нужно указательное местоимение these.",
        c1_question=(
            "Free weights such as a dumbbell demand greater stabilizer recruitment than "
            "guided machines. When should beginners still start with machines?"
        ),
        c1_reply=(
            "Guided machines reduce coordination overhead early on, helping novices build "
            "baseline strength safely before progressing to free weights."
        ),
        c1_slip="Guided machines help novices building strength before to progress.",
        c1_target="Guided machines help novices build strength before progressing.",
        c1_tip_ru="После предлога before ставим герундий: before progressing.",
    ),
    XrObjectItem(
        env="gym",
        word="treadmill",
        translation="беговая дорожка",
        ipa="/ˈtɹɛdmɪl/",
        scene_desc="A runner jogs steadily on a treadmill displaying pace and heart rate.",
        a1_question="What is the man doing on the treadmill?",
        a1_reply="He is running on the treadmill.",
        a1_slip="He run on treadmill now.",
        a1_target="He is running on the treadmill now.",
        a1_tip_ru="Для действия в момент речи ставим is + глагол с -ing: is running.",
        b1_question="How long do you usually warm up on the treadmill before lifting weights?",
        b1_reply="I usually walk briskly for ten minutes to warm up my legs.",
        b1_slip="I am usually walking ten minutes before lift weights.",
        b1_target="I usually walk for ten minutes before lifting weights.",
        b1_tip_ru="Со словом usually используем Present Simple: I usually walk.",
        c1_question=(
            "Indoor treadmill sessions guarantee controlled pacing, whereas outdoor runs "
            "offer varied terrain. How would you balance the two in a marathon block?"
        ),
        c1_reply=(
            "I would reserve the treadmill for structured tempo intervals in poor weather "
            "and keep long runs outdoors to condition joints for real pavement."
        ),
        c1_slip="I would reserve treadmill for tempo runs to conditioning joints.",
        c1_target="I would reserve the treadmill for tempo runs to condition joints.",
        c1_tip_ru="После частицы to для выражения цели нужен инфинитив: to condition.",
    ),
    XrObjectItem(
        env="museum",
        word="exhibit",
        translation="экспонат",
        ipa="/ɪɡˈzɪbɪt/",
        scene_desc="A softly lit glass case displays an ancient bronze exhibit in a quiet gallery.",
        a1_question="Can we touch the old exhibit inside the glass?",
        a1_reply="No, we must not touch it.",
        a1_slip="No, we must not to touch it.",
        a1_target="No, we must not touch it.",
        a1_tip_ru="После must not частица to не ставится.",
        b1_question=(
            "This exhibit has no Russian audio guide. Ask the staff where to read about it."
        ),
        b1_reply="Excuse me, is there a printed brochure explaining this exhibit?",
        b1_slip="Excuse me, does there exist brochure about this exhibit?",
        b1_target="Excuse me, is there a brochure about this exhibit?",
        b1_tip_ru="Естественный вопрос о наличии предмета — Is there a...?",
        c1_question=(
            "Interactive digital overlays are transforming every museum exhibit. Could "
            "excessive screen mediation distract visitors from the artifact itself?"
        ),
        c1_reply=(
            "Augmented layers work best when they illuminate provenance quietly rather "
            "than competing with the physical object for attention."
        ),
        c1_slip="Augmented layers works best when it illuminates provenance quietly.",
        c1_target="Augmented layers work best when they illuminate provenance quietly.",
        c1_tip_ru="Согласуем множественное число layers с work и местоимением they.",
    ),
    XrObjectItem(
        env="museum",
        word="sculpture",
        translation="скульптура",
        ipa="/ˈskʌlptʃə/",
        scene_desc="A marble sculpture stands on a tall white pedestal under a skylight.",
        a1_question="What colour is the marble sculpture?",
        a1_reply="The sculpture is white.",
        a1_slip="Sculpture have white colour.",
        a1_target="The sculpture is white.",
        a1_tip_ru="Для описания цвета в английском используют is white, а не have colour.",
        b1_question=(
            "You notice the sculpture was carved two thousand years ago. Share your reaction."
        ),
        b1_reply="It is amazing that the marble details were preserved for so many centuries.",
        b1_slip="It is amazed that details preserved for centuries.",
        b1_target="It is amazing that the details were preserved for centuries.",
        b1_tip_ru=(
            "Предмет вызывает удивление — amazing (а не amazed); "
            "детали сохранились — were preserved."
        ),
        c1_question=(
            "Many classical sculptures were originally painted in vivid pigments. Why does "
            "the myth of pure white marble persist in popular imagination?"
        ),
        c1_reply=(
            "Centuries of weathered ruins shaped Renaissance taste, cementing an aesthetic "
            "ideal that modern spectroscopy has only recently overturned."
        ),
        c1_slip="Modern spectroscopy only recently overturned that aesthetic ideal.",
        c1_target="Modern spectroscopy has only recently overturned that aesthetic ideal.",
        c1_tip_ru=(
            "Со словом recently для актуального результата лучше Present Perfect: has overturned."
        ),
    ),
    XrObjectItem(
        env="library",
        word="bookshelf",
        translation="книжная полка",
        ipa="/ˈbʊkʃɛlf/",
        scene_desc="Floor-to-ceiling wooden bookshelves hold reference guides and novels.",
        a1_question="Look along the wall. What is full of books?",
        a1_reply="The tall bookshelf is full of books.",
        a1_slip="Tall bookshelf are full of books.",
        a1_target="The tall bookshelf is full of books.",
        a1_tip_ru="Bookshelf в единственном числе требует глагол is.",
        b1_question="You cannot find a history book on the top bookshelf. Ask the librarian.",
        b1_reply="Hello, I have been looking for this history book, but the shelf is empty.",
        b1_slip="Hello, I look for this book since twenty minutes.",
        b1_target="Hello, I have been looking for this book for twenty minutes.",
        b1_tip_ru="С указанием отрезка времени используем предлог for, а не since.",
        c1_question=(
            "With instant search online, what unique cognitive value does browsing a "
            "physical bookshelf still provide?"
        ),
        c1_reply=(
            "Physical proximity encourages serendipitous discovery, exposing readers to "
            "adjacent ideas they never knew to query."
        ),
        c1_slip="Physical proximity exposes readers for adjacent ideas.",
        c1_target="Physical proximity exposes readers to adjacent ideas.",
        c1_tip_ru="Глагол expose требует предлог to: expose someone to something.",
    ),
    XrObjectItem(
        env="library",
        word="bookmark",
        translation="закладка",
        ipa="/ˈbʊkmɑːɹk/",
        scene_desc="A leather bookmark peeks out from an open hardcover novel on a reading desk.",
        a1_question="Why is there a small ribbon inside the book?",
        a1_reply="It is a bookmark to save the page.",
        a1_slip="It bookmark for save page.",
        a1_target="It is a bookmark to save the page.",
        a1_tip_ru="Добавляем связку is и инфинитив цели to save.",
        b1_question="You borrowed a library book and lost your bookmark inside. What do you check?",
        b1_reply="I check the return date stamped inside the cover before leaving.",
        b1_slip="I checking return date before I will leave.",
        b1_target="I check the return date before I leave.",
        b1_tip_ru="В придаточном времени после before не ставят will: просто before I leave.",
        c1_question=(
            "Digital readers sync highlights automatically, yet paper books with a simple "
            "bookmark remain popular for deep study. Why?"
        ),
        c1_reply=(
            "Spatial memory of where a passage sits on a physical page often anchors "
            "recall more effectively than endless vertical scrolling."
        ),
        c1_slip="Spatial memory anchors recall more effective than scrolling.",
        c1_target="Spatial memory anchors recall more effectively than scrolling.",
        c1_tip_ru="Для описания глагола anchors нужно наречие effectively.",
    ),
    XrObjectItem(
        env="hotel",
        word="key card",
        translation="ключ-карта",
        ipa="/kiː kɑːrd/",
        scene_desc="A reception desk clerk programs a plastic key card for room 408.",
        a1_question="The receptionist hands you a small card. What is it for?",
        a1_reply="It is a key card for my room.",
        a1_slip="It is key card to my room.",
        a1_target="It is a key card for my room.",
        a1_tip_ru="Для обозначения назначения предмета ставим предлог for и артикль a.",
        b1_question=(
            "Your key card stopped working outside room 408. Explain the issue at reception."
        ),
        b1_reply="Excuse me, my key card will not unlock the door. Could you reactivate it?",
        b1_slip="Excuse me, my key card does not opening my door.",
        b1_target="Excuse me, my key card is not opening my door.",
        b1_tip_ru="В отрицании Present Continuous нужен is not, а не does not.",
        c1_question=(
            "Hotels are replacing plastic key cards with smartphone NFC access. What edge "
            "cases should hospitality teams plan for?"
        ),
        c1_reply=(
            "Dead phone batteries and roaming outages mean properties still need a fast "
            "physical fallback at the front desk."
        ),
        c1_slip="Dead batteries means properties still need physical fallback.",
        c1_target="Dead batteries and outages mean properties still need a physical fallback.",
        c1_tip_ru="Составное подлежащее во множественном числе требует глагол mean без -s.",
    ),
    XrObjectItem(
        env="hotel",
        word="elevator",
        translation="лифт",
        ipa="/ˈɛlɪveɪtə/",
        scene_desc="Chrome elevator doors open in a hotel lobby showing floor buttons 1 to 12.",
        a1_question="Our room is on floor four. How do we go up?",
        a1_reply="We take the elevator to floor four.",
        a1_slip="We go by elevator on fourth floor.",
        a1_target="We take the elevator to the fourth floor.",
        a1_tip_ru="Направление «на четвёртый этаж» — to the fourth floor.",
        b1_question="The elevator is out of order today. Ask the clerk where the stairs are.",
        b1_reply="Since the elevator is out of order, could you show me the stairs?",
        b1_slip="Because elevator is broken, where is the stairs?",
        b1_target="Because the elevator is out of order, where are the stairs?",
        b1_tip_ru="Слово stairs всегда множественного числа: where are the stairs.",
        c1_question=(
            "Destination-dispatch elevators group passengers by floor before boarding. "
            "Why do they reduce wait times in high-rise towers?"
        ),
        c1_reply=(
            "By clustering riders headed to the same zone, each cab makes fewer stops "
            "and returns to the lobby significantly faster."
        ),
        c1_slip="Each cab make less stops and return faster.",
        c1_target="Each cab makes fewer stops and returns faster.",
        c1_tip_ru="С исчисляемыми существительными stops используем fewer, а не less.",
    ),
    XrObjectItem(
        env="pharmacy",
        word="prescription",
        translation="рецепт врача",
        ipa="/pɹɪˈskɹɪpʃən/",
        scene_desc="A pharmacist in a bright pharmacy counter reviews a printed prescription.",
        a1_question="What paper do you give the pharmacist for strong medicine?",
        a1_reply="I give a prescription from my doctor.",
        a1_slip="I give recipe from doctor.",
        a1_target="I give a prescription from my doctor.",
        a1_tip_ru="Рецепт врача — prescription (recipe используют только для кулинарных блюд).",
        b1_question="You need cough syrup without a prescription. Ask the pharmacist for advice.",
        b1_reply="Could you recommend something for a dry cough that needs no prescription?",
        b1_slip="Could you advise me something from cough without recipe?",
        b1_target="Could you recommend something for a cough without a prescription?",
        b1_tip_ru="«Средство от кашля» — something for a cough, а рецепт врача — prescription.",
        c1_question=(
            "Electronic prescription systems aim to cut dispensing errors. How do they also "
            "affect patient adherence to chronic medication?"
        ),
        c1_reply=(
            "Automated refill reminders and direct pharmacy routing remove friction, "
            "making it far less likely that patients miss doses between visits."
        ),
        c1_slip="Automated reminders make it less likely that patients will missing doses.",
        c1_target="Automated reminders make it less likely that patients miss doses.",
        c1_tip_ru="После will нельзя ставить форму на -ing напрямую: просто miss или will miss.",
    ),
    XrObjectItem(
        env="pharmacy",
        word="bandage",
        translation="бинт",
        ipa="/ˈbændɪdʒ/",
        scene_desc=(
            "First-aid supplies including sterile bandages and antiseptic sit on a pharmacy shelf."
        ),
        a1_question="You cut your finger slightly. What do you buy?",
        a1_reply="I buy a small bandage.",
        a1_slip="I am buying small bandage every time I cut finger.",
        a1_target="I buy a small bandage.",
        a1_tip_ru="Перед исчисляемым bandage нужен артикль a.",
        b1_question="Ask the pharmacist how often you should change the bandage on your wrist.",
        b1_reply="How often should I change this bandage to keep the cut clean?",
        b1_slip="How often I should change this bandage?",
        b1_target="How often should I change this bandage?",
        b1_tip_ru="В прямом вопросе ставим should перед подлежащим: should I change.",
        c1_question=(
            "Hydrocolloid bandages have replaced dry gauze for many minor wounds. What "
            "clinical principle explains that shift?"
        ),
        c1_reply=(
            "Maintaining a moist, sealed microenvironment accelerates cell migration and "
            "reduces scabbing compared with leaving a wound exposed to air."
        ),
        c1_slip="Maintaining a sealed environment accelerate healing compared to air.",
        c1_target="Maintaining a sealed environment accelerates healing.",
        c1_tip_ru="Герундий Maintaining в роли подлежащего требует глагол с -s: accelerates.",
    ),
)


GRAMMAR_NODE_DRILLS: Final[tuple[GrammarNodeDrillSpec, ...]] = (
    GrammarNodeDrillSpec(
        code="present_simple",
        cefr="A1",
        rule_ru=(
            "Present Simple описывает привычки и факты. С he, she, it к глаголу "
            "добавляется окончание -s/-es, а в вопросах и отрицаниях используется does."
        ),
        example_one="She drinks green tea every morning.",
        example_two="Does he live near the metro?",
        prompt_en="Tell me one thing your friend does every weekend.",
        mistake_en="My friend play football every Sunday.",
        correction_en="My friend plays football every Sunday.",
        mistake_summary_ru="Пропущено окончание -s в 3-м лице единственного числа Present Simple.",
        tip_ru="С подлежащим my friend (he/she) к глаголу play нужно добавить -s: plays.",
    ),
    GrammarNodeDrillSpec(
        code="adverbs_of_frequency",
        cefr="A1",
        rule_ru=(
            "Наречия частоты (always, usually, often, sometimes, never) ставятся "
            "перед смысловым глаголом, но после глагола be."
        ),
        example_one="I usually cook dinner at seven.",
        example_two="She is always on time for meetings.",
        prompt_en="How often do you read before sleep?",
        mistake_en="I read always before sleep.",
        correction_en="I always read before sleep.",
        mistake_summary_ru="Наречие частоты always поставлено после смыслового глагола read.",
        tip_ru="Ставим always перед смысловым глаголом: I always read.",
    ),
    GrammarNodeDrillSpec(
        code="present_continuous",
        cefr="A1",
        rule_ru=(
            "Present Continuous (am/is/are + глагол с -ing) описывает действие, "
            "которое происходит прямо сейчас или временно в эти дни."
        ),
        example_one="I am waiting for the bus right now.",
        example_two="They are learning English this year.",
        prompt_en="What are you doing right now?",
        mistake_en="I sitting at my desk now.",
        correction_en="I am sitting at my desk now.",
        mistake_summary_ru="Пропущен вспомогательный глагол am в Present Continuous.",
        tip_ru="В Present Continuous обязательно ставим am/is/are перед глаголом с -ing.",
    ),
    GrammarNodeDrillSpec(
        code="past_simple",
        cefr="A2",
        rule_ru=(
            "Past Simple описывает завершённые действия в прошлом (yesterday, last week). "
            "В отрицаниях и вопросах используем did + начальную форму глагола."
        ),
        example_one="We visited Kazan last summer.",
        example_two="Did you buy tickets yesterday?",
        prompt_en="Where did you go last weekend?",
        mistake_en="Did you went to the cinema yesterday?",
        correction_en="Did you go to the cinema yesterday?",
        mistake_summary_ru="После did использована вторая форма went вместо начальной go.",
        tip_ru="Когда в вопросе уже есть did, смысловой глагол возвращается в начальную форму: go.",
    ),
    GrammarNodeDrillSpec(
        code="past_continuous",
        cefr="A2",
        rule_ru=(
            "Past Continuous (was/were + глагол с -ing) показывает фоновый процесс "
            "в прошлом, который часто прерывается коротким действием в Past Simple."
        ),
        example_one="I was cooking dinner when the phone rang.",
        example_two="They were walking home at eight o'clock.",
        prompt_en="What were you doing when the rain started?",
        mistake_en="I was walk home when the rain started.",
        correction_en="I was walking home when the rain started.",
        mistake_summary_ru="В Past Continuous пропущено окончание -ing после was.",
        tip_ru="После was/were для длительного процесса всегда добавляем -ing: was walking.",
    ),
    GrammarNodeDrillSpec(
        code="present_perfect",
        cefr="B1",
        rule_ru=(
            "Present Perfect (have/has + V3) связывает прошлый опыт или результат "
            "с настоящим моментом, без точного указания времени в прошлом."
        ),
        example_one="I have already finished the report.",
        example_two="Have you ever tried Japanese ramen?",
        prompt_en="What new skill have you practised this month?",
        mistake_en="I have finished the book yesterday.",
        correction_en="I finished the book yesterday.",
        mistake_summary_ru="Present Perfect использован с закрытым временем yesterday.",
        tip_ru="С точным прошлым временем (yesterday, in 2022) используем Past Simple: finished.",
    ),
    GrammarNodeDrillSpec(
        code="past_perfect",
        cefr="B2",
        rule_ru=(
            "Past Perfect (had + V3) показывает действие, которое завершилось раньше "
            "другого события в прошлом."
        ),
        example_one="The train had already left when we reached the station.",
        example_two="She realized she had forgotten her keys at home.",
        prompt_en="Describe a moment when something had already happened before you arrived.",
        mistake_en="When I arrived, the film already started.",
        correction_en="When I arrived, the film had already started.",
        mistake_summary_ru="Не выделено предшествующее действие в прошлом через had + V3.",
        tip_ru=(
            "Чтобы показать, что фильм начался ещё до вашего прихода, "
            "ставим had already started."
        ),
    ),
    GrammarNodeDrillSpec(
        code="conditionals_first",
        cefr="B1",
        rule_ru=(
            "First Conditional описывает реальные условия в будущем: "
            "if + Present Simple, а в главной части will + начальная форма."
        ),
        example_one="If it rains tomorrow, we will stay inside.",
        example_two="You will catch the train if you leave now.",
        prompt_en="What will you do if you have a free evening tomorrow?",
        mistake_en="If it will rain tomorrow, I will stay home.",
        correction_en="If it rains tomorrow, I will stay home.",
        mistake_summary_ru="Использован will внутри условной части после if.",
        tip_ru="В части с if будущее время не ставим — используем Present Simple: If it rains.",
    ),
    GrammarNodeDrillSpec(
        code="conditionals_second",
        cefr="B2",
        rule_ru=(
            "Second Conditional описывает воображаемые или маловероятные ситуации сейчас: "
            "if + Past Simple, а в главной части would + начальная форма."
        ),
        example_one="If I lived by the sea, I would swim every morning.",
        example_two="What would you change if you had more time?",
        prompt_en="If you could visit any country next month, where would you go?",
        mistake_en="If I would have more time, I would learn piano.",
        correction_en="If I had more time, I would learn piano.",
        mistake_summary_ru="Использован would в части условия после if.",
        tip_ru=(
            "После if в воображаемом условии ставим Past Simple (had), "
            "а would оставляем во второй части."
        ),
    ),
    GrammarNodeDrillSpec(
        code="passive_voice",
        cefr="B2",
        rule_ru=(
            "Passive Voice (be в нужном времени + V3) используют, когда важнее само "
            "действие или результат, а не исполнитель."
        ),
        example_one="This bridge was built in 1905.",
        example_two="Fresh bread is baked here every morning.",
        prompt_en="Tell me about an object around you using the passive voice.",
        mistake_en="This jacket made in Italy.",
        correction_en="This jacket was made in Italy.",
        mistake_summary_ru="В страдательном залоге пропущен вспомогательный глагол was.",
        tip_ru="Страдательный залог всегда требует форму глагола be + V3: was made.",
    ),
)
