package ru.yazykoved.yazykoved_mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Locale

class YazykovedHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val REQUEST_CODE_LEARN = 3101
        private const val REQUEST_CODE_VOCAB_REVIEW = 3102

        fun updateAll(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val component = ComponentName(appContext, YazykovedHomeWidgetProvider::class.java)
            val widgetIds = manager.getAppWidgetIds(component)
            for (widgetId in widgetIds) {
                updateWidget(appContext, manager, widgetId)
            }
        }

        fun requestPin(context: Context): Boolean = runCatching {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            if (!manager.isRequestPinAppWidgetSupported) {
                false
            } else {
                val provider = ComponentName(appContext, YazykovedHomeWidgetProvider::class.java)
                manager.requestPinAppWidget(provider, null, null)
            }
        }.getOrDefault(false)

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(
                MainActivity.PLATFORM_PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val cefrLevel = prefs.getString(MainActivity.KEY_WIDGET_CEFR_LEVEL, "A1")
                ?.trim()
                ?.takeIf { it.isNotEmpty() }
                ?.uppercase(Locale.ROOT)
                ?: "A1"
            val currentStreak = prefs.getInt(MainActivity.KEY_WIDGET_CURRENT_STREAK, 0)
                .coerceAtLeast(0)
            val dailyXpEarned = prefs.getInt(MainActivity.KEY_WIDGET_DAILY_XP_EARNED, 0)
                .coerceAtLeast(0)
            val dailyGoalXp = prefs.getInt(MainActivity.KEY_WIDGET_DAILY_GOAL_XP, 50)
                .coerceAtLeast(1)
            val dueVocabCount = prefs.getInt(MainActivity.KEY_WIDGET_DUE_VOCAB_COUNT, 0)
                .coerceAtLeast(0)
            val localeCode = prefs.getString(MainActivity.KEY_WIDGET_LOCALE_CODE, null)
                ?.trim()
                ?.takeIf { it.isNotEmpty() }
                ?: Locale.getDefault().language

            val isRussian = localeCode.lowercase(Locale.ROOT).startsWith("ru")
            val streakLabel = if (isRussian) {
                "\u26A1 $currentStreak \u0434\u043D."
            } else {
                val unit = if (currentStreak == 1) "day" else "days"
                "\u26A1 $currentStreak $unit"
            }
            val titleLabel = if (isRussian) {
                "\u0423\u0440\u043E\u043A \u043D\u0430 \u0441\u0435\u0433\u043E\u0434\u043D\u044F"
            } else {
                "Daily lesson"
            }
            val xpLabel = "$dailyXpEarned / $dailyGoalXp XP"
            val vocabLabel = if (isRussian) {
                "\u0421\u043B\u043E\u0432\u0430\u0440\u044C \u00B7 $dueVocabCount"
            } else {
                "Vocab \u00B7 $dueVocabCount"
            }
            val ctaDescription = if (isRussian) {
                "\u041D\u0430\u0447\u0430\u0442\u044C \u0443\u0440\u043E\u043A"
            } else {
                "Start lesson"
            }

            val views = RemoteViews(context.packageName, R.layout.widget_yazykoved_home)
            views.setTextViewText(R.id.widget_streak_pill, streakLabel)
            views.setTextViewText(R.id.widget_cefr_badge, cefrLevel)
            views.setTextViewText(R.id.widget_title, titleLabel)
            views.setTextViewText(R.id.widget_xp_subtitle, xpLabel)
            views.setProgressBar(
                R.id.widget_xp_progress,
                dailyGoalXp,
                dailyXpEarned.coerceAtMost(dailyGoalXp),
                false,
            )
            views.setTextViewText(R.id.widget_vocab_pill, vocabLabel)
            views.setContentDescription(R.id.widget_cta_button, ctaDescription)

            val learnPendingIntent = buildRoutePendingIntent(
                context = context,
                route = "/learn",
                requestCode = REQUEST_CODE_LEARN,
            )
            val vocabPendingIntent = buildRoutePendingIntent(
                context = context,
                route = "/vocab/review",
                requestCode = REQUEST_CODE_VOCAB_REVIEW,
            )
            views.setOnClickPendingIntent(R.id.widget_root, learnPendingIntent)
            views.setOnClickPendingIntent(R.id.widget_cta_button, learnPendingIntent)
            views.setOnClickPendingIntent(R.id.widget_vocab_pill, vocabPendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun buildRoutePendingIntent(
            context: Context,
            route: String,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = MainActivity.ACTION_OPEN_ROUTE
                putExtra(MainActivity.EXTRA_TARGET_ROUTE, route)
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
