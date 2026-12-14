// MoodVoice Android Home Screen Widget — Jetpack Glance (Story 6.8 / FR54, FR55, API 26+)
// Privacy Guarantee: Strictly displays Readiness Score (1-10), baseline direction, timestamp,
// and deep links — NEVER emotional labels, coach reflections, or user notes on the Home Screen.
// Target: Add to Android app module after `pnpm tauri android init`.

package com.moodvoice.app.widget

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import org.json.JSONObject
import java.io.File

data class ReadinessWidgetSnapshot(
    val hasCheckInToday: Boolean = false,
    val readinessScore: Int? = null,
    val baselineStatus: String = "building",
    val deepLinkDashboard: String = "moodvoice://dashboard",
    val deepLinkCheckIn: String = "moodvoice://check-in",
)

class MoodVoiceGlanceWidget : GlanceAppWidget() {

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val snapshot = loadSnapshot(context)
        provideContent {
            MoodVoiceWidgetContent(snapshot)
        }
    }

    private fun loadSnapshot(context: Context): ReadinessWidgetSnapshot {
        return try {
            val file = File(context.filesDir, "widget_snapshot.json")
            if (!file.exists()) return ReadinessWidgetSnapshot()
            val json = JSONObject(file.readText())
            ReadinessWidgetSnapshot(
                hasCheckInToday = json.optBoolean("hasCheckInToday", false),
                readinessScore = if (json.isNull("readinessScore")) null else json.optInt("readinessScore"),
                baselineStatus = json.optString("baselineStatus", "building"),
                deepLinkDashboard = json.optString("deepLinkDashboard", "moodvoice://dashboard"),
                deepLinkCheckIn = json.optString("deepLinkCheckIn", "moodvoice://check-in"),
            )
        } catch (_: Exception) {
            ReadinessWidgetSnapshot()
        }
    }

    @Composable
    private fun MoodVoiceWidgetContent(snapshot: ReadinessWidgetSnapshot) {
        val dashboardIntent = Intent(Intent.ACTION_VIEW, Uri.parse(snapshot.deepLinkDashboard))
        val checkInIntent = Intent(Intent.ACTION_VIEW, Uri.parse(snapshot.deepLinkCheckIn))

        val baselineText = when (snapshot.baselineStatus) {
            "above" -> "Above baseline"
            "below" -> "Below baseline"
            "at" -> "At baseline"
            else -> "Building baseline"
        }

        Column(
            modifier = GlanceModifier
                .fillMaxSize()
                .background(Color(0xFF16181A))
                .cornerRadius(16.dp)
                .padding(14.dp)
                .clickable(actionStartActivity(dashboardIntent)),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = "MoodVoice",
                    style = TextStyle(
                        color = ColorProvider(Color(0xFFA2ABB3)),
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                    ),
                )
            }

            Spacer(modifier = GlanceModifier.height(6.dp))

            if (snapshot.hasCheckInToday && snapshot.readinessScore != null) {
                Text(
                    text = "${snapshot.readinessScore} / 10",
                    style = TextStyle(
                        color = ColorProvider(Color.White),
                        fontSize = 28.sp,
                        fontWeight = FontWeight.Bold,
                    ),
                )
                Text(
                    text = baselineText,
                    style = TextStyle(color = ColorProvider(Color(0xFFA2ABB3)), fontSize = 12.sp),
                )
            } else {
                Text(
                    text = "No check-in today",
                    style = TextStyle(
                        color = ColorProvider(Color.White),
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Bold,
                    ),
                )
            }

            Spacer(modifier = GlanceModifier.height(8.dp))

            Text(
                text = "Check In",
                style = TextStyle(
                    color = ColorProvider(Color.White),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                ),
                modifier = GlanceModifier
                    .background(Color(0xFF5B9A8B))
                    .cornerRadius(12.dp)
                    .padding(horizontal = 12.dp, vertical = 6.dp)
                    .clickable(actionStartActivity(checkInIntent)),
            )
        }
    }
}

class MoodVoiceGlanceWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = MoodVoiceGlanceWidget()
}
