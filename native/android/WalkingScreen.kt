package com.kyotoibuki.walking

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import kotlinx.coroutines.launch
import kotlinx.coroutines.CancellationException

// Prototype; requires Compose, lifecycle-compose and Health Connect dependencies.
@Composable
fun WalkingScreen() {
    val context = LocalContext.current
    val reader = remember(context) { WalkingDistance(context) }
    val scope = rememberCoroutineScope()
    val owner = LocalLifecycleOwner.current
    var distance by remember { mutableStateOf<WalkingDistance.DailyDistance?>(null) }
    var status by remember { mutableStateOf("Health Connect の接続状況を確認してください。") }
    var busy by remember { mutableStateOf(false) }

    fun refresh() {
        if (busy) return
        busy = true
        distance = null
        scope.launch {
            try {
                distance = reader.today()
                status = distance?.let { it.date + " の取得距離" } ?: "距離データがありません。"
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                status = "距離を取得できません。接続と読み取り許可を確認してください。"
            } finally { busy = false }
        }
    }

    val launcher = rememberLauncherForActivityResult(
        PermissionController.createRequestPermissionResultContract()
    ) { granted ->
        if (granted.containsAll(reader.permissions)) refresh()
        else status = "距離の読み取り許可が必要です。"
    }

    DisposableEffect(owner, reader) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) refresh()
        }
        owner.lifecycle.addObserver(observer)
        onDispose { owner.lifecycle.removeObserver(observer) }
    }

    Column(Modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Text("京の息吹", style = MaterialTheme.typography.headlineLarge)
        Text("今日の移動距離")
        Text(distance?.let { "%.2f km".format(it.km) } ?: "— km",
            style = MaterialTheme.typography.displayMedium)
        Text(status)
        Button(enabled = !busy, onClick = {
            if (reader.sdkStatus() == HealthConnectClient.SDK_AVAILABLE) {
                launcher.launch(reader.permissions)
            } else status = "Health Connect が利用できません。"
        }) { Text("Health Connect に接続") }
        OutlinedButton(enabled = !busy, onClick = { refresh() }) { Text("距離を更新") }
        Text("歩行以外の移動距離を含む場合があります。旅への反映は開発中です。")
    }
}
