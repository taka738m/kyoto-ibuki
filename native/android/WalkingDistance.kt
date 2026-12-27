package com.kyotoibuki.walking

import android.content.Context
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.request.AggregateRequest
import androidx.health.connect.client.time.TimeRangeFilter
import java.time.LocalDate
import java.time.ZonedDateTime

// Prototype: requires AndroidX Health Connect dependency, manifest
// permissions, permission rationale UI and runtime permission launcher.
// DistanceRecord may include activities other than walking.
class WalkingDistance(private val context: Context) {
    data class DailyDistance(val date: String, val km: Double)
    val permissions = setOf(
        HealthPermission.getReadPermission(DistanceRecord::class)
    )

    fun sdkStatus(): Int = HealthConnectClient.getSdkStatus(context)

    suspend fun today(): DailyDistance? {
        check(sdkStatus() == HealthConnectClient.SDK_AVAILABLE) {
            "Health Connect is unavailable"
        }
        val client = HealthConnectClient.getOrCreate(context)
        check(client.permissionController.getGrantedPermissions().containsAll(permissions)) {
            "Distance read permission is required"
        }
        val now = ZonedDateTime.now()
        val date: LocalDate = now.toLocalDate()
        val start = date.atStartOfDay(now.zone).toInstant()
        val end = now.toInstant()
        if (!end.isAfter(start)) return null
        val result = client.aggregate(
            AggregateRequest(
                metrics = setOf(DistanceRecord.DISTANCE_TOTAL),
                timeRangeFilter = TimeRangeFilter.between(start, end)
            )
        )
        val distance = result[DistanceRecord.DISTANCE_TOTAL] ?: return null
        return DailyDistance(date.toString(), distance.inKilometers)
    }
}
