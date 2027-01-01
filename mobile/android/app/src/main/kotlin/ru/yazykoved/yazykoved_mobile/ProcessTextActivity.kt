package ru.yazykoved.yazykoved_mobile

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.text.Editable
import android.text.InputType
import android.text.TextUtils
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.animation.DecelerateInterpolator
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.TextView
import java.util.Locale
import java.util.UUID
import java.util.concurrent.Executors

class ProcessTextActivity : Activity() {
    companion object {
        private const val DISMISS_AFTER_SAVE_MS = 550L
        private const val MAX_WORD_LENGTH = 120
        private const val MIN_WORDS_FOR_MINI_READER = 3
        private const val SCRIM_COLOR = 0x73000000.toInt()
        private const val COLOR_TEXT_PRIMARY = 0xFFFFFFFF.toInt()
        private const val COLOR_TEXT_SECONDARY = 0xFF8E8E93.toInt()
        private const val COLOR_TEXT_TERTIARY = 0xFF6E6E6E.toInt()
        private const val COLOR_AMBER = 0xFFF5B71A.toInt()
        private const val COLOR_MINT = 0xFF28B872.toInt()
        private const val COLOR_INK_DARK = 0xFF000000.toInt()
        private const val COLOR_HANDLE = 0xFF2C2C2E.toInt()
        private const val COLOR_INPUT_FILL = 0xFF1A1A1D.toInt()
        private const val COLOR_INPUT_STROKE = 0xFF26262A.toInt()
        private val whitespaceRegex = Regex("\\s+")
        private val outerPunctuationRegex = Regex("^[^\\p{L}\\p{N}]+|[^\\p{L}\\p{N}]+$")
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val lookupExecutor = Executors.newSingleThreadExecutor()
    private val chipViews = ArrayList<Pair<TextView, String>>()

    private lateinit var sheetContainer: LinearLayout
    private lateinit var subtitleView: TextView
    private lateinit var chipsScrollView: HorizontalScrollView
    private lateinit var chipsContainer: LinearLayout
    private lateinit var translationInput: EditText
    private lateinit var statusBanner: TextView
    private lateinit var saveButton: TextView

    private var rawSelectedText: String = ""
    private var displaySelectedText: String = ""
    private var wordToSave: String = ""
    private var contextSentenceToSave: String? = null
    private var isRussianLocale: Boolean = false
    private var isUpdatingInputProgrammatically: Boolean = false
    private var userEditedTranslation: Boolean = false
    private var isSaving: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val incoming = intent?.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)
            ?.toString()
            ?.trim()
            .orEmpty()
        if (incoming.isEmpty()) {
            finishOverlay()
            return
        }

        rawSelectedText = incoming
        displaySelectedText = incoming.replace(whitespaceRegex, " ").trim()
        val words = displaySelectedText.split(' ').filter { it.isNotEmpty() }
        val wordCount = words.size
        val cleaned = if (wordCount == 1) {
            displaySelectedText.replace(outerPunctuationRegex, "").ifEmpty { displaySelectedText }
        } else {
            displaySelectedText
        }
        wordToSave = cleaned.take(MAX_WORD_LENGTH)
        contextSentenceToSave = if (wordCount >= 2 && displaySelectedText != wordToSave) {
            displaySelectedText
        } else {
            null
        }
        isRussianLocale = Locale.getDefault().language.lowercase(Locale.ROOT).startsWith("ru")

        buildOverlayHierarchy(showMiniReaderCta = wordCount >= MIN_WORDS_FOR_MINI_READER)
        runOfflineLookup(wordToSave)
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        lookupExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun buildOverlayHierarchy(showMiniReaderCta: Boolean) {
        val root = FrameLayout(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
            setBackgroundColor(SCRIM_COLOR)
            isClickable = true
            setOnClickListener { finishOverlay() }
        }

        val horizontalPadding = dp(20)
        val topPadding = dp(12)
        val baseBottomPadding = dp(20)

        sheetContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = getDrawable(R.drawable.process_text_sheet_bg)
            isClickable = true
            isFocusable = true
            setPadding(horizontalPadding, topPadding, horizontalPadding, baseBottomPadding)
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.BOTTOM,
            )
        }

        val handleView = View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(99).toFloat()
                setColor(COLOR_HANDLE)
            }
            layoutParams = LinearLayout.LayoutParams(dp(36), dp(4)).apply {
                gravity = Gravity.CENTER_HORIZONTAL
                bottomMargin = dp(12)
            }
        }
        sheetContainer.addView(handleView)

        val headerRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
        }

        val brandLabel = TextView(this).apply {
            text = if (isRussianLocale) "\u042F\u0417\u042B\u041A\u041E\u0412\u0415\u0414" else "YAZYKOVED"
            setTextColor(COLOR_TEXT_SECONDARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            letterSpacing = 0.12f
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        headerRow.addView(brandLabel)

        val closeButton = TextView(this).apply {
            text = "\u00D7"
            setTextColor(COLOR_TEXT_SECONDARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            gravity = Gravity.CENTER
            includeFontPadding = false
            background = getDrawable(R.drawable.process_text_chip_bg)
            contentDescription = if (isRussianLocale) "\u0417\u0430\u043A\u0440\u044B\u0442\u044C" else "Close"
            layoutParams = LinearLayout.LayoutParams(dp(34), dp(34))
            setOnClickListener {
                triggerClickHaptic()
                finishOverlay()
            }
        }
        headerRow.addView(closeButton)
        sheetContainer.addView(headerRow)

        val headlineView = TextView(this).apply {
            text = displaySelectedText
            setTextColor(COLOR_TEXT_PRIMARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            typeface = Typeface.SERIF
            maxLines = 3
            ellipsize = TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(8)
            }
        }
        sheetContainer.addView(headlineView)

        subtitleView = TextView(this).apply {
            text = if (isRussianLocale) {
                "\u041F\u043E\u0438\u0441\u043A \u0432 \u043E\u0444\u043B\u0430\u0439\u043D-\u0441\u043B\u043E\u0432\u0430\u0440\u0435..."
            } else {
                "Looking up offline dictionary..."
            }
            setTextColor(COLOR_TEXT_SECONDARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(4)
            }
        }
        sheetContainer.addView(subtitleView)

        chipsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        chipsScrollView = HorizontalScrollView(this).apply {
            isHorizontalScrollBarEnabled = false
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(12)
            }
            addView(chipsContainer)
        }
        sheetContainer.addView(chipsScrollView)

        translationInput = EditText(this).apply {
            hint = if (isRussianLocale) "\u041F\u0435\u0440\u0435\u0432\u043E\u0434" else "Translation"
            setTextColor(COLOR_TEXT_PRIMARY)
            setHintTextColor(COLOR_TEXT_TERTIARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            imeOptions = EditorInfo.IME_ACTION_DONE
            isSingleLine = true
            setPadding(dp(16), dp(13), dp(16), dp(13))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(16).toFloat()
                setColor(COLOR_INPUT_FILL)
                setStroke(dp(1), COLOR_INPUT_STROKE)
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(14)
            }
            setOnEditorActionListener { _, actionId, _ ->
                if (actionId == EditorInfo.IME_ACTION_DONE) {
                    handleSaveTapped()
                    true
                } else {
                    false
                }
            }
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
                override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = Unit
                override fun afterTextChanged(s: Editable?) {
                    if (!isUpdatingInputProgrammatically) {
                        userEditedTranslation = true
                        syncChipSelection(s?.toString()?.trim().orEmpty())
                    }
                    if (!isSaving && statusBanner.visibility == View.VISIBLE) {
                        statusBanner.visibility = View.GONE
                    }
                }
            })
        }
        sheetContainer.addView(translationInput)

        statusBanner = TextView(this).apply {
            visibility = View.GONE
            gravity = Gravity.CENTER
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(10)
            }
        }
        sheetContainer.addView(statusBanner)

        saveButton = TextView(this).apply {
            text = if (isRussianLocale) {
                "\u0421\u043E\u0445\u0440\u0430\u043D\u0438\u0442\u044C \u0432 \u0441\u043B\u043E\u0432\u0430\u0440\u044C"
            } else {
                "Save to vocabulary"
            }
            setTextColor(COLOR_INK_DARK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            gravity = Gravity.CENTER
            background = getDrawable(R.drawable.process_text_cta_bg)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(50),
            ).apply {
                topMargin = dp(16)
            }
            setOnClickListener { handleSaveTapped() }
        }
        sheetContainer.addView(saveButton)

        if (showMiniReaderCta) {
            val miniReaderButton = TextView(this).apply {
                text = if (isRussianLocale) {
                    "\u041E\u0442\u043A\u0440\u044B\u0442\u044C \u0432 Mini Reader"
                } else {
                    "Open in Mini Reader"
                }
                setTextColor(COLOR_TEXT_PRIMARY)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                gravity = Gravity.CENTER
                background = getDrawable(R.drawable.process_text_chip_bg)
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    dp(46),
                ).apply {
                    topMargin = dp(10)
                }
                setOnClickListener { handleOpenMiniReader() }
            }
            sheetContainer.addView(miniReaderButton)
        }

        root.addView(sheetContainer)
        root.setOnApplyWindowInsetsListener { _, insets ->
            val bottomInset = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                insets.getInsets(WindowInsets.Type.navigationBars() or WindowInsets.Type.ime()).bottom
            } else {
                @Suppress("DEPRECATION")
                insets.systemWindowInsetBottom
            }
            sheetContainer.setPadding(
                horizontalPadding,
                topPadding,
                horizontalPadding,
                baseBottomPadding + bottomInset,
            )
            insets
        }

        setContentView(root)

        sheetContainer.translationY = dp(64).toFloat()
        sheetContainer.alpha = 0f
        sheetContainer.animate()
            .translationY(0f)
            .alpha(1f)
            .setDuration(180L)
            .setInterpolator(DecelerateInterpolator())
            .start()
    }

    private fun runOfflineLookup(query: String) {
        lookupExecutor.execute {
            val entry = OfflineDictLookup.lookup(applicationContext, query)
            mainHandler.post {
                if (isFinishing || isDestroyed) {
                    return@post
                }
                applyLookupResult(entry)
            }
        }
    }

    private fun applyLookupResult(entry: OfflineDictionaryEntry?) {
        if (entry == null || entry.suggestions.isEmpty()) {
            subtitleView.text = if (isRussianLocale) {
                "\u0412\u0432\u0435\u0434\u0438\u0442\u0435 \u043F\u0435\u0440\u0435\u0432\u043E\u0434 \u0432\u0440\u0443\u0447\u043D\u0443\u044E"
            } else {
                "Enter translation manually"
            }
            chipsScrollView.visibility = View.GONE
            return
        }

        val transcription = entry.transcription?.takeIf { it.isNotBlank() }
        subtitleView.text = when {
            transcription != null -> transcription
            isRussianLocale -> "\u0412\u044B\u0431\u0435\u0440\u0438\u0442\u0435 \u043F\u0435\u0440\u0435\u0432\u043E\u0434"
            else -> "Select a translation"
        }

        chipsContainer.removeAllViews()
        chipViews.clear()

        entry.suggestions.forEachIndexed { index, suggestion ->
            val chip = TextView(this).apply {
                text = suggestion.translation
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                setPadding(dp(14), dp(8), dp(14), dp(8))
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply {
                    if (index > 0) {
                        marginStart = dp(8)
                    }
                }
                setOnClickListener {
                    triggerClickHaptic()
                    selectSuggestion(suggestion.translation)
                }
            }
            chipsContainer.addView(chip)
            chipViews.add(chip to suggestion.translation)
        }

        chipsScrollView.visibility = View.VISIBLE

        if (!userEditedTranslation && translationInput.text.isNullOrBlank()) {
            selectSuggestion(entry.suggestions.first().translation)
        } else {
            syncChipSelection(translationInput.text?.toString()?.trim().orEmpty())
        }
    }

    private fun selectSuggestion(translation: String) {
        isUpdatingInputProgrammatically = true
        translationInput.setText(translation)
        translationInput.setSelection(translationInput.text?.length ?: 0)
        isUpdatingInputProgrammatically = false
        syncChipSelection(translation)
    }

    private fun syncChipSelection(activeValue: String) {
        val normalized = activeValue.lowercase(Locale.ROOT)
        for ((chip, value) in chipViews) {
            val selected = normalized.isNotEmpty() && value.lowercase(Locale.ROOT) == normalized
            chip.background = getDrawable(
                if (selected) {
                    R.drawable.process_text_chip_selected_bg
                } else {
                    R.drawable.process_text_chip_bg
                },
            )
            chip.setTextColor(if (selected) COLOR_AMBER else COLOR_TEXT_PRIMARY)
        }
    }

    private fun handleSaveTapped() {
        if (isSaving) {
            return
        }
        val translation = translationInput.text?.toString()?.trim().orEmpty()
        if (translation.isEmpty()) {
            triggerClickHaptic()
            statusBanner.text = if (isRussianLocale) {
                "\u0412\u0432\u0435\u0434\u0438\u0442\u0435 \u043F\u0435\u0440\u0435\u0432\u043E\u0434"
            } else {
                "Enter a translation"
            }
            statusBanner.setTextColor(COLOR_AMBER)
            statusBanner.visibility = View.VISIBLE
            translationInput.requestFocus()
            return
        }

        isSaving = true
        saveButton.isEnabled = false
        saveButton.alpha = 0.72f

        MainActivity.appendCapturedWord(
            context = applicationContext,
            id = UUID.randomUUID().toString(),
            word = wordToSave,
            translation = translation,
            contextSentence = contextSentenceToSave,
        )

        triggerClickHaptic()
        statusBanner.text = if (isRussianLocale) {
            "\u0421\u043E\u0445\u0440\u0430\u043D\u0435\u043D\u043E \u0432 \u0441\u043B\u043E\u0432\u0430\u0440\u044C \u2713"
        } else {
            "Saved to vocabulary \u2713"
        }
        statusBanner.setTextColor(COLOR_MINT)
        statusBanner.visibility = View.VISIBLE

        mainHandler.postDelayed({ finishOverlay() }, DISMISS_AFTER_SAVE_MS)
    }

    private fun handleOpenMiniReader() {
        triggerClickHaptic()
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            action = MainActivity.ACTION_OPEN_MINI_READER
            putExtra(MainActivity.EXTRA_MINI_READER_TEXT, rawSelectedText)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        }
        startActivity(launchIntent)
        finishOverlay()
    }

    private fun triggerClickHaptic() {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        } ?: return
        if (!vibrator.hasVibrator()) {
            return
        }
        val effect = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            VibrationEffect.createPredefined(VibrationEffect.EFFECT_CLICK)
        } else {
            VibrationEffect.createOneShot(14L, 180)
        }
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val attrs = VibrationAttributes.Builder()
                    .setUsage(VibrationAttributes.USAGE_TOUCH)
                    .build()
                vibrator.vibrate(effect, attrs)
            } else {
                vibrator.vibrate(effect)
            }
        }
    }

    private fun finishOverlay() {
        if (isFinishing) {
            return
        }
        finish()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, 0, 0)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
}
