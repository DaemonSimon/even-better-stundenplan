package app.betterstundenplan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Startbildschirm-Widget "Heute". Die Daten schreibt die Dart-Seite. */
class TimetableWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, render(context, widgetData))
        }
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        background(context, "refresh")
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        background(context, "disabled")
    }

    private fun background(context: Context, action: String) {
        HomeWidgetBackgroundIntent
            .getBroadcast(context, Uri.parse("stundenwidget://$action"))
            .send()
    }

    private fun render(context: Context, prefs: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.timetable_widget)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
        )
        views.setOnClickPendingIntent(
            R.id.widget_refresh,
            HomeWidgetBackgroundIntent.getBroadcast(
                context, Uri.parse("stundenwidget://refresh"),
            ),
        )
        views.removeAllViews(R.id.widget_rows)

        val data = prefs.getString("timetable", null)?.let {
            runCatching { JSONObject(it) }.getOrNull()
        }
        val day = data?.let { currentDay(it) }
        if (day == null) {
            views.setTextViewText(R.id.widget_title, "Stundenplan")
            views.setTextViewText(R.id.widget_status, "")
            showMessage(views, "App öffnen und anmelden, um den Plan zu laden.")
            return views
        }

        val demo = if (data.optBoolean("demo")) " (Demo)" else ""
        views.setTextViewText(R.id.widget_title, day.getString("title") + demo)
        views.setTextViewText(
            R.id.widget_status,
            if (isLoading(prefs)) "Lädt…"
            else status(data.optLong("fetchedAt")),
        )

        val rows = day.getJSONArray("rows")
        if (rows.length() == 0) {
            showMessage(views, "Kein Unterricht")
            return views
        }
        views.setViewVisibility(R.id.widget_message, View.GONE)
        for (index in 0 until rows.length()) {
            val row = rows.getJSONObject(index)
            val line = RemoteViews(context.packageName, R.layout.timetable_widget_row)
            val substitution = row.optBoolean("substitution")
            line.setTextViewText(R.id.row_time, row.getString("time"))
            val teacher = row.optString("teacher")
            line.setTextViewText(
                R.id.row_subject,
                row.getString("subject") +
                    if (teacher.isEmpty()) "" else " · $teacher",
            )
            val oldRoom = row.optString("oldRoom")
            if (oldRoom.isEmpty()) {
                line.setTextViewText(R.id.row_room, row.getString("room"))
            } else {
                // Raumänderung: neuer Raum orange, alter rot durchgestrichen.
                val text = row.getString("room") + "  " + oldRoom
                val start = text.length - oldRoom.length
                val spans = android.text.SpannableString(text)
                spans.setSpan(
                    android.text.style.StrikethroughSpan(), start, text.length, 0,
                )
                spans.setSpan(
                    android.text.style.ForegroundColorSpan(Color.parseColor("#FF6B6B")),
                    start, text.length, 0,
                )
                line.setTextViewText(R.id.row_room, spans)
                line.setTextColor(R.id.row_room, Color.parseColor("#FF9F1C"))
            }
            line.setViewVisibility(
                R.id.row_note, if (substitution) View.VISIBLE else View.GONE,
            )
            if (substitution) {
                line.setTextColor(R.id.row_subject, Color.parseColor("#FF9F1C"))
            }
            views.addView(R.id.widget_rows, line)
        }
        return views
    }

    /**
     * Läuft gerade ein Nachladen? Wird die App dabei beendet, bleibt der
     * Startzeitpunkt stehen – nach zwei Minuten gilt er daher als erledigt.
     */
    private fun isLoading(prefs: SharedPreferences): Boolean {
        val since = prefs.getString("loadingSince", null)?.toLongOrNull() ?: return false
        return System.currentTimeMillis() - since < 2 * 60 * 1000
    }

    private fun showMessage(views: RemoteViews, text: String) {
        views.setViewVisibility(R.id.widget_message, View.VISIBLE)
        views.setTextViewText(R.id.widget_message, text)
    }

    /**
     * Erster gespeicherter Tag ab heute; ist der heutige Unterricht vorbei,
     * der nächste.
     */
    private fun currentDay(data: JSONObject): JSONObject? {
        val days = data.optJSONArray("days") ?: return null
        val now = Calendar.getInstance()
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now.time)
        val minutes = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        // Ende der Stunden 1-8 in Minuten ab Mitternacht.
        val ends = intArrayOf(0, 535, 580, 645, 690, 750, 795, 870, 915)
        for (index in 0 until days.length()) {
            val day = days.getJSONObject(index)
            val date = day.getString("date")
            if (date < today) continue
            val last = day.optInt("lastPeriod").coerceIn(0, 8)
            val over = date == today && last > 0 && minutes >= ends[last]
            if (over && index + 1 < days.length()) continue
            return day
        }
        return null
    }

    private fun status(fetchedAt: Long): String {
        if (fetchedAt <= 0) return ""
        val format = SimpleDateFormat("yyyyMMdd", Locale.US)
        val sameDay = format.format(Date(fetchedAt)) == format.format(Date())
        val pattern = if (sameDay) "HH:mm" else "dd.MM. HH:mm"
        return "Stand " + SimpleDateFormat(pattern, Locale.GERMANY).format(Date(fetchedAt))
    }
}
