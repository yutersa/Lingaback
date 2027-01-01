package ru.yazykoved.yazykoved_mobile

import android.content.Context
import java.util.Locale
import java.util.zip.GZIPInputStream

data class OfflineTranslationSuggestion(
    val translation: String,
    val partOfSpeech: String?,
)

data class OfflineDictionaryEntry(
    val lemma: String,
    val transcription: String?,
    val suggestions: List<OfflineTranslationSuggestion>,
)

object OfflineDictLookup {
    private const val ASSET_PATH = "flutter_assets/assets/dictionary/en_ru_compact.tsv.gz"
    private const val MAX_SUGGESTIONS = 6

    private val outerPunctuationRegex = Regex("^[^\\p{L}\\p{N}]+|[^\\p{L}\\p{N}]+$")
    private val whitespaceRegex = Regex("\\s+")
    private val knownPosTags = setOf("n", "v", "adj", "adv", "prep", "conj", "pron", "phr")
    private val vowels = setOf('a', 'e', 'i', 'o', 'u', 'y')

    private val irregularLemmas = mapOf(
        "am" to "be",
        "is" to "be",
        "are" to "be",
        "was" to "be",
        "were" to "be",
        "been" to "be",
        "being" to "be",
        "had" to "have",
        "has" to "have",
        "did" to "do",
        "done" to "do",
        "does" to "do",
        "went" to "go",
        "gone" to "go",
        "goes" to "go",
        "said" to "say",
        "made" to "make",
        "took" to "take",
        "taken" to "take",
        "came" to "come",
        "saw" to "see",
        "seen" to "see",
        "knew" to "know",
        "known" to "know",
        "got" to "get",
        "gotten" to "get",
        "gave" to "give",
        "given" to "give",
        "found" to "find",
        "thought" to "think",
        "told" to "tell",
        "became" to "become",
        "left" to "leave",
        "felt" to "feel",
        "brought" to "bring",
        "began" to "begin",
        "begun" to "begin",
        "kept" to "keep",
        "held" to "hold",
        "wrote" to "write",
        "written" to "write",
        "stood" to "stand",
        "heard" to "hear",
        "meant" to "mean",
        "met" to "meet",
        "ran" to "run",
        "paid" to "pay",
        "sat" to "sit",
        "spoke" to "speak",
        "spoken" to "speak",
        "lay" to "lie",
        "lain" to "lie",
        "led" to "lead",
        "grew" to "grow",
        "grown" to "grow",
        "lost" to "lose",
        "fell" to "fall",
        "fallen" to "fall",
        "sent" to "send",
        "built" to "build",
        "understood" to "understand",
        "drew" to "draw",
        "drawn" to "draw",
        "broke" to "break",
        "broken" to "break",
        "spent" to "spend",
        "rose" to "rise",
        "risen" to "rise",
        "drove" to "drive",
        "driven" to "drive",
        "bought" to "buy",
        "wore" to "wear",
        "worn" to "wear",
        "chose" to "choose",
        "chosen" to "choose",
        "ate" to "eat",
        "eaten" to "eat",
        "drank" to "drink",
        "drunk" to "drink",
        "flew" to "fly",
        "flown" to "fly",
        "forgot" to "forget",
        "forgotten" to "forget",
        "forgave" to "forgive",
        "forgiven" to "forgive",
        "froze" to "freeze",
        "frozen" to "freeze",
        "hid" to "hide",
        "hidden" to "hide",
        "rode" to "ride",
        "ridden" to "ride",
        "rang" to "ring",
        "rung" to "ring",
        "shook" to "shake",
        "shaken" to "shake",
        "shone" to "shine",
        "shot" to "shoot",
        "sang" to "sing",
        "sung" to "sing",
        "sank" to "sink",
        "sunk" to "sink",
        "slept" to "sleep",
        "sold" to "sell",
        "swam" to "swim",
        "swum" to "swim",
        "taught" to "teach",
        "tore" to "tear",
        "torn" to "tear",
        "threw" to "throw",
        "thrown" to "throw",
        "woke" to "wake",
        "woken" to "wake",
        "won" to "win",
        "caught" to "catch",
        "fought" to "fight",
        "sought" to "seek",
        "beaten" to "beat",
        "bent" to "bend",
        "bit" to "bite",
        "bitten" to "bite",
        "bled" to "bleed",
        "blew" to "blow",
        "blown" to "blow",
        "bound" to "bind",
        "bred" to "breed",
        "burnt" to "burn",
        "crept" to "creep",
        "dealt" to "deal",
        "dreamt" to "dream",
        "dug" to "dig",
        "fed" to "feed",
        "fled" to "flee",
        "forbade" to "forbid",
        "forbidden" to "forbid",
        "ground" to "grind",
        "hung" to "hang",
        "knelt" to "kneel",
        "laid" to "lay",
        "leapt" to "leap",
        "learnt" to "learn",
        "lent" to "lend",
        "lit" to "light",
        "mistook" to "mistake",
        "mistaken" to "mistake",
        "overcame" to "overcome",
        "proven" to "prove",
        "shrank" to "shrink",
        "shrunk" to "shrink",
        "slid" to "slide",
        "smelt" to "smell",
        "sown" to "sow",
        "sped" to "speed",
        "spelt" to "spell",
        "spilt" to "spill",
        "spoilt" to "spoil",
        "spun" to "spin",
        "stank" to "stink",
        "stunk" to "stink",
        "stole" to "steal",
        "stolen" to "steal",
        "strode" to "stride",
        "stridden" to "stride",
        "strove" to "strive",
        "striven" to "strive",
        "struck" to "strike",
        "stuck" to "stick",
        "stung" to "sting",
        "swept" to "sweep",
        "swollen" to "swell",
        "swore" to "swear",
        "sworn" to "swear",
        "swung" to "swing",
        "underwent" to "undergo",
        "undergone" to "undergo",
        "wept" to "weep",
        "withdrew" to "withdraw",
        "withdrawn" to "withdraw",
        "wove" to "weave",
        "woven" to "weave",
        "wrung" to "wring",
        "children" to "child",
        "men" to "man",
        "women" to "woman",
        "people" to "person",
        "mice" to "mouse",
        "teeth" to "tooth",
        "feet" to "foot",
        "geese" to "goose",
        "lives" to "life",
        "knives" to "knife",
        "wives" to "wife",
        "leaves" to "leaf",
        "wolves" to "wolf",
        "halves" to "half",
        "shelves" to "shelf",
        "thieves" to "thief",
        "calves" to "calf",
        "loaves" to "loaf",
        "scarves" to "scarf",
        "oxen" to "ox",
        "lice" to "louse",
        "cacti" to "cactus",
        "fungi" to "fungus",
        "nuclei" to "nucleus",
        "syllabi" to "syllabus",
        "alumni" to "alumnus",
        "analyses" to "analysis",
        "bases" to "basis",
        "crises" to "crisis",
        "diagnoses" to "diagnosis",
        "hypotheses" to "hypothesis",
        "oases" to "oasis",
        "theses" to "thesis",
        "criteria" to "criterion",
        "phenomena" to "phenomenon",
        "indices" to "index",
        "appendices" to "appendix",
        "matrices" to "matrix",
        "vertices" to "vertex",
        "better" to "good",
        "best" to "good",
        "worse" to "bad",
        "worst" to "bad",
        "further" to "far",
        "furthest" to "far",
        "farther" to "far",
        "farthest" to "far",
        "elder" to "old",
        "eldest" to "old",
    )

    private val loadLock = Any()

    @Volatile
    private var cachedEntries: Map<String, String>? = null

    fun normalizeQuery(raw: String): String =
        raw.replace('\u2019', '\'')
            .replace('\u2018', '\'')
            .trim()
            .replace(outerPunctuationRegex, "")
            .replace(whitespaceRegex, " ")
            .trim()
            .lowercase(Locale.ROOT)

    fun lookup(context: Context, query: String): OfflineDictionaryEntry? {
        val normalized = normalizeQuery(query)
        if (normalized.isEmpty()) {
            return null
        }
        val entries = ensureLoaded(context)
        if (entries.isEmpty()) {
            return null
        }
        val candidates = resolveCandidateLemmas(normalized)
        for (candidate in candidates) {
            val rawTail = entries[candidate] ?: continue
            val parsed = parseTail(candidate, rawTail)
            if (parsed != null && parsed.suggestions.isNotEmpty()) {
                return parsed
            }
        }
        return null
    }

    private fun ensureLoaded(context: Context): Map<String, String> {
        cachedEntries?.let { return it }
        synchronized(loadLock) {
            cachedEntries?.let { return it }
            val loaded = runCatching {
                context.applicationContext.assets.open(ASSET_PATH).use { raw ->
                    GZIPInputStream(raw).bufferedReader(Charsets.UTF_8).use { reader ->
                        val map = HashMap<String, String>(40_000)
                        reader.forEachLine { rawLine ->
                            val line = if (rawLine.endsWith('\r')) {
                                rawLine.substring(0, rawLine.length - 1)
                            } else {
                                rawLine
                            }
                            if (line.isEmpty()) {
                                return@forEachLine
                            }
                            val firstTab = line.indexOf('\t')
                            if (firstTab <= 0 || firstTab >= line.length - 1) {
                                return@forEachLine
                            }
                            val word = line.substring(0, firstTab).trim().lowercase(Locale.ROOT)
                            if (word.isNotEmpty()) {
                                map[word] = line.substring(firstTab + 1)
                            }
                        }
                        map
                    }
                }
            }.getOrElse { emptyMap() }
            if (loaded.isNotEmpty()) {
                cachedEntries = loaded
            }
            return loaded
        }
    }

    private fun resolveCandidateLemmas(clean: String): List<String> {
        if (clean.isEmpty()) {
            return emptyList()
        }
        val candidates = ArrayList<String>(8)
        val seen = HashSet<String>(8)

        fun addCandidate(value: String) {
            if (value.isNotEmpty() && seen.add(value)) {
                candidates.add(value)
            }
        }

        addCandidate(clean)
        irregularLemmas[clean]?.let(::addCandidate)

        if (!clean.contains(' ')) {
            appendRegularMorphology(clean, ::addCandidate)
            return candidates
        }

        val firstSpace = clean.indexOf(' ')
        if (firstSpace > 0) {
            val firstWord = clean.substring(0, firstSpace)
            val suffix = clean.substring(firstSpace)
            for (lemma in singleWordLemmas(firstWord)) {
                addCandidate("$lemma$suffix")
            }
        }

        val lastSpace = clean.lastIndexOf(' ')
        if (lastSpace > 0 && lastSpace < clean.length - 1) {
            val prefix = clean.substring(0, lastSpace + 1)
            val lastWord = clean.substring(lastSpace + 1)
            for (lemma in singleWordLemmas(lastWord)) {
                addCandidate("$prefix$lemma")
            }
        }

        return candidates
    }

    private fun singleWordLemmas(word: String): List<String> {
        val results = ArrayList<String>(6)
        val seen = HashSet<String>(6)
        seen.add(word)

        fun add(value: String) {
            if (value.isNotEmpty() && seen.add(value)) {
                results.add(value)
            }
        }

        irregularLemmas[word]?.let(::add)
        appendRegularMorphology(word, ::add)
        return results
    }

    private fun appendRegularMorphology(
        word: String,
        addCandidate: (String) -> Unit,
    ) {
        if (word.endsWith("ies") && word.length > 4) {
            addCandidate("${word.substring(0, word.length - 3)}y")
        }
        if (word.endsWith("ves") && word.length > 4) {
            val stem = word.substring(0, word.length - 3)
            addCandidate("${stem}f")
            addCandidate("${stem}fe")
        }
        if (word.endsWith("s") &&
            word.length > 3 &&
            !word.endsWith("ss") &&
            !word.endsWith("us") &&
            !word.endsWith("is")
        ) {
            addCandidate(word.substring(0, word.length - 1))
        }
        if (word.endsWith("es") && word.length > 3) {
            addCandidate(word.substring(0, word.length - 2))
        }

        if (word.endsWith("ied") && word.length > 4) {
            addCandidate("${word.substring(0, word.length - 3)}y")
        } else if (word.endsWith("ed") && word.length > 3) {
            val stem = word.substring(0, word.length - 2)
            if (hasDoubledFinalConsonant(stem)) {
                addCandidate(stem)
                addCandidate(stem.substring(0, stem.length - 1))
            } else {
                addCandidate("${stem}e")
                addCandidate(stem)
            }
        }

        if (word.endsWith("ying") && word.length > 4) {
            val stem = word.substring(0, word.length - 4)
            addCandidate("${stem}ie")
            addCandidate("${stem}y")
        } else if (word.endsWith("ing") && word.length > 4) {
            val stem = word.substring(0, word.length - 3)
            if (hasDoubledFinalConsonant(stem)) {
                addCandidate(stem)
                addCandidate(stem.substring(0, stem.length - 1))
            } else {
                addCandidate("${stem}e")
                addCandidate(stem)
            }
        }

        if (word.endsWith("ier") && word.length > 4) {
            addCandidate("${word.substring(0, word.length - 3)}y")
        } else if (word.endsWith("er") && word.length > 4) {
            val stem = word.substring(0, word.length - 2)
            if (hasDoubledFinalConsonant(stem)) {
                addCandidate(stem)
                addCandidate(stem.substring(0, stem.length - 1))
            } else {
                addCandidate("${stem}e")
                addCandidate(stem)
            }
        }

        if (word.endsWith("iest") && word.length > 5) {
            addCandidate("${word.substring(0, word.length - 4)}y")
        } else if (word.endsWith("est") && word.length > 4) {
            val stem = word.substring(0, word.length - 3)
            if (hasDoubledFinalConsonant(stem)) {
                addCandidate(stem)
                addCandidate(stem.substring(0, stem.length - 1))
            } else {
                addCandidate("${stem}e")
                addCandidate(stem)
            }
        }

        if (word.endsWith("ily") && word.length > 4) {
            addCandidate("${word.substring(0, word.length - 3)}y")
        } else if (word.endsWith("ly") && word.length > 4) {
            val stem = word.substring(0, word.length - 2)
            addCandidate(stem)
            addCandidate("${stem}e")
            if (word[word.length - 3] != 'l') {
                addCandidate("${word.substring(0, word.length - 1)}e")
            }
        }
    }

    private fun hasDoubledFinalConsonant(stem: String): Boolean {
        if (stem.length < 3) {
            return false
        }
        val last = stem[stem.length - 1]
        val prev = stem[stem.length - 2]
        if (last != prev) {
            return false
        }
        return last in 'a'..'z' && last !in vowels
    }

    private fun parseTail(lemma: String, tail: String): OfflineDictionaryEntry? {
        val tabIndex = tail.indexOf('\t')
        if (tabIndex < 0) {
            return null
        }
        val rawIpa = tail.substring(0, tabIndex).trim()
        val transcription = rawIpa.ifEmpty { null }
        val rawSenses = tail.substring(tabIndex + 1).trim()
        if (rawSenses.isEmpty()) {
            return null
        }

        val suggestions = ArrayList<OfflineTranslationSuggestion>(MAX_SUGGESTIONS)
        val seen = HashSet<String>(MAX_SUGGESTIONS)

        for (rawSense in rawSenses.split(';')) {
            if (suggestions.size >= MAX_SUGGESTIONS) {
                break
            }
            val sense = rawSense.trim()
            if (sense.isEmpty()) {
                continue
            }
            var partOfSpeech: String? = null
            var translationsPart = sense
            val colonIndex = sense.indexOf(':')
            if (colonIndex > 0) {
                val maybePos = sense.substring(0, colonIndex).trim().lowercase(Locale.ROOT)
                if (maybePos in knownPosTags) {
                    partOfSpeech = maybePos
                    translationsPart = sense.substring(colonIndex + 1)
                }
            }
            for (rawTranslation in translationsPart.split('|')) {
                if (suggestions.size >= MAX_SUGGESTIONS) {
                    break
                }
                val translation = rawTranslation.trim()
                if (translation.isEmpty()) {
                    continue
                }
                if (seen.add(translation.lowercase(Locale.ROOT))) {
                    suggestions.add(
                        OfflineTranslationSuggestion(
                            translation = translation,
                            partOfSpeech = partOfSpeech,
                        ),
                    )
                }
            }
        }

        if (suggestions.isEmpty()) {
            return null
        }

        return OfflineDictionaryEntry(
            lemma = lemma,
            transcription = transcription,
            suggestions = suggestions,
        )
    }
}
