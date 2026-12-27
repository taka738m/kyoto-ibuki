package com.kyotoibuki.walking

import android.content.Context
import org.json.JSONObject

// Local-only prototype. Use a single instance on the UI thread.
class JourneyLedger(context: Context) {
    private val prefs = context.getSharedPreferences("kyotoJourneyV1", Context.MODE_PRIVATE)
    val goals = linkedMapOf("kyoto" to 5.0, "kiyomizu" to 3.0,
        "kinkaku" to 2.0, "arashiyama" to 4.0, "gion" to 3.0)
    private fun load() = JSONObject(prefs.getString("ledger", "{}") ?: "{}")
    fun apply(sample: WalkingDistance.DailyDistance, destination: String): Double {
        require(destination in goals && sample.km.isFinite() && sample.km >= 0)
        java.time.LocalDate.parse(sample.date)
        val root = load()
        val daily = root.optJSONObject("daily") ?: JSONObject()
        val distances = root.optJSONObject("distances") ?: JSONObject()
        val previous = daily.optDouble(sample.date, 0.0)
        val delta = (sample.km - previous).coerceAtLeast(0.0)
        daily.put(sample.date, maxOf(previous, sample.km))
        distances.put(destination, distances.optDouble(destination, 0.0) + delta)
        root.put("daily", daily).put("distances", distances)
        check(prefs.edit().putString("ledger", root.toString()).commit()) { "Save failed" }
        return delta
    }
    fun progress(destination: String): Double {
        val goal = requireNotNull(goals[destination])
        return ((load().optJSONObject("distances")?.optDouble(destination, 0.0) ?: 0.0) / goal).coerceIn(0.0, 1.0)
    }
}
