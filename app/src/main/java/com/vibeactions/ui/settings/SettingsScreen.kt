package com.vibeactions.ui.settings

import com.vibeactions.ui.common.TypingDots
import android.content.Intent
import com.vibeactions.ui.common.SentenceKeyboard
import com.vibeactions.R
import com.vibeactions.widget.MacroWidgetProvider
import com.vibeactions.widget.MacroWidgetConfigActivity
import androidx.compose.material.icons.filled.Widgets
import androidx.compose.material.icons.filled.PlayCircle
import androidx.compose.ui.res.vectorResource
import com.vibeactions.billing.License
import com.vibeactions.billing.LicenseStatus
import com.vibeactions.billing.TRIAL_DAYS
import com.vibeactions.ui.common.unlockLabel
import androidx.compose.material.icons.filled.Add
import android.content.Context
import android.content.ComponentName
import android.appwidget.AppWidgetManager
import android.app.PendingIntent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.foundation.border
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.AutoAwesome
import androidx.compose.material.icons.filled.Backup
import androidx.compose.material.icons.filled.Bedtime
import androidx.compose.material.icons.filled.Checklist
import androidx.compose.material.icons.filled.Download
import androidx.compose.material.icons.filled.MonitorHeart
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.PhoneAndroid
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.filled.Upload
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import com.vibeactions.ui.common.ScreenHeader
import com.vibeactions.ui.editor.EditorSection
import com.vibeactions.ui.editor.Hint
import com.vibeactions.ui.editor.SwitchRow
import com.vibeactions.ui.theme.ErrorRed
import com.vibeactions.ui.theme.FoxGreen
import com.vibeactions.ui.theme.JetBrainsMono
import androidx.hilt.navigation.compose.hiltViewModel
import com.vibeactions.BuildConfig
import com.vibeactions.data.AppSettings
import com.vibeactions.ui.theme.OnSurface
import com.vibeactions.ui.theme.OnSurfaceVariant
import com.vibeactions.ui.theme.Primary
import com.vibeactions.ui.common.BackgroundSetting
import com.vibeactions.ui.common.rememberAiConsentGate
import com.vibeactions.ui.setup.isXiaomi
import com.vibeactions.util.GEMINI_API_KEY_URL
import com.vibeactions.util.GEMINI_KEY_VIDEO_URL
import com.vibeactions.util.GEMINI_MODELS
import com.vibeactions.util.formatMinuteOfDay
import com.vibeactions.util.geminiGenerate
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    vm: SettingsViewModel = hiltViewModel(),
    onOpenHealth: () -> Unit = {},
    onOpenSetup: () -> Unit = {},
    onShowGuide: () -> Unit = {},
    onUnlock: () -> Unit = {}
) {
    val context = LocalContext.current
    val snackbar = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val focusManager = LocalFocusManager.current
    val aiConsentGate = rememberAiConsentGate()
    var pendingExport by remember { mutableStateOf<String?>(null) }
    var apiKey by remember { mutableStateOf(vm.getApiKey()) }
    var savedKey by remember { mutableStateOf(vm.getApiKey()) }
    var apiKeyVisible by remember { mutableStateOf(false) }
    var systemPrompt by remember { mutableStateOf(vm.getSystemPrompt()) }
    var model by remember { mutableStateOf(vm.getModel()) }
    var modelExpanded by remember { mutableStateOf(false) }
    var apiTestResult by remember { mutableStateOf<String?>(null) }
    var apiTestLoading by remember { mutableStateOf(false) }
    var quietEnabled by remember { mutableStateOf(AppSettings.quietHoursEnabled(context)) }
    var quietStart by remember { mutableStateOf(AppSettings.quietStartMinute(context)) }
    var quietEnd by remember { mutableStateOf(AppSettings.quietEndMinute(context)) }
    var showQuietStart by remember { mutableStateOf(false) }
    var showQuietEnd by remember { mutableStateOf(false) }
    var includeKeyInBackup by remember { mutableStateOf(false) }
    // Saving a key switches AI on, so the user must first agree to text going to Google.
    fun withKeyConsent(action: () -> Unit) = if (apiKey.isBlank()) action() else aiConsentGate(action)

    val createDoc = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        val content = pendingExport
        if (uri != null && content != null) {
            scope.launch(Dispatchers.IO) {
                context.contentResolver.openOutputStream(uri)?.use { it.write(content.toByteArray()) }
            }
        }
    }
    val openDoc = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            scope.launch(Dispatchers.IO) {
                val text = context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
                if (text != null) vm.importBackup(text) { result ->
                    val message = result.fold(
                        onSuccess = { "Imported $it macros" },
                        onFailure = { "Import failed: ${it.message?.take(80) ?: "invalid file"}" }
                    )
                    scope.launch { snackbar.showSnackbar(message) }
                }
            }
        }
    }

    // Not every launcher lets an app place a widget for the user; then the card only explains how.
    val canPinWidget = remember { AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported }

    Box(Modifier.fillMaxSize()) {
        Column(
            Modifier
                .fillMaxSize()
                // The window no longer pans for the keyboard (adjustResize): shrink the scroll area
                // instead, so the focused field scrolls into view and the title stays put.
                .imePadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 8.dp)
                .padding(bottom = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            ScreenHeader("settings")

            // ── Licence: on top while there's something to do, at the bottom once bought ──────
            val license by License.status.collectAsState()
            if (license != LicenseStatus.Unlocked) LicenseSection(license, onUnlock)

            // ── Phone: the things that keep macros firing ─────────────────────────────────
            EditorSection(Icons.Default.PhoneAndroid, "PHONE", Primary) {
                Column {
                    NavRow(
                        Icons.Default.Checklist, "Phone setup",
                        // Texts are only mentioned once a macro uses them (see SmsAccess).
                        (if (com.vibeactions.util.SmsAccess.inUse(context)) "SMS, notifications" else "Notifications") +
                            ", exact alarms, battery" + if (isXiaomi()) ", Xiaomi" else "",
                        onOpenSetup
                    )
                    NavRow(Icons.Default.MonitorHeart, "Health check", "Next fire times and permission status", onOpenHealth)
                    NavRow(Icons.Default.School, "Intro guide", "Setup, permissions and AI key — step by step", onShowGuide)
                }
            }

            // ── Widget: run a macro from the home screen ──────────────────────────────────
            EditorSection(Icons.Default.Widgets, "HOME-SCREEN WIDGET", Primary) {
                Hint("Put any macro on your home screen as a one-tap button — handy for manual macros like \"Running late\".")
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    WidgetStep(1, "Long-press an empty spot on your home screen and tap Widgets.")
                    WidgetStep(2, "Find TextFox and drag \"Macro button\" onto the screen.")
                    WidgetStep(3, "Pick the macro it should run. One tap runs it, and the button shows the macro's name and when it last ran.")
                }
                if (canPinWidget) {
                    Button(onClick = { pinMacroWidget(context) }, modifier = Modifier.fillMaxWidth()) {
                        Icon(Icons.Default.Add, null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text("Add to home screen")
                    }
                }
            }

            // ── Quiet hours ───────────────────────────────────────────────────────────────
            EditorSection(Icons.Default.Bedtime, "QUIET HOURS", Primary) {
                SwitchRow(
                    "Pause auto-replies at night",
                    "Auto-replies (incl. AI and missed-call texts) wait out the window and are sent right after it ends. Scheduled and manual sends still go through.",
                    quietEnabled
                ) { quietEnabled = it; AppSettings.setQuietHoursEnabled(context, it) }
                if (quietEnabled) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        TimeTile("FROM", formatMinuteOfDay(quietStart), Modifier.weight(1f)) { showQuietStart = true }
                        TimeTile("TO", formatMinuteOfDay(quietEnd), Modifier.weight(1f)) { showQuietEnd = true }
                    }
                }
            }

            // ── AI ────────────────────────────────────────────────────────────────────────
            EditorSection(Icons.Default.AutoAwesome, "AI · GEMINI", Primary, trailing = {
                val on = savedKey.isNotBlank()
                Text(
                    if (on) "Key saved" else "Off",
                    color = if (on) Primary else OnSurfaceVariant,
                    style = MaterialTheme.typography.labelMedium
                )
            }) {
                OutlinedTextField(
                    value = apiKey,
                    onValueChange = { apiKey = it },
                    label = { Text("Gemini API key") },
                    placeholder = { Text("Paste your key here") },
                    visualTransformation = if (apiKeyVisible) VisualTransformation.None
                        else PasswordVisualTransformation(),
                    trailingIcon = {
                        IconButton(onClick = { apiKeyVisible = !apiKeyVisible }) {
                            Icon(
                                if (apiKeyVisible) Icons.Default.VisibilityOff else Icons.Default.Visibility,
                                contentDescription = if (apiKeyVisible) "Hide key" else "Show key"
                            )
                        }
                    },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                if (apiKey.isBlank()) {
                    NavRow(
                        Icons.AutoMirrored.Filled.OpenInNew, "Get a free API key",
                        "Google AI Studio: sign in → \"Create API key\" → copy it and paste it above."
                    ) { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(GEMINI_API_KEY_URL))) }
                    NavRow(
                        Icons.Default.PlayCircle, "Watch how",
                        "A 49-second video that walks you through getting the key."
                    ) { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(GEMINI_KEY_VIDEO_URL))) }
                }
                OutlinedTextField(
                    value = systemPrompt,
                    onValueChange = { systemPrompt = it },
                    label = { Text("System prompt (optional)") },
                    placeholder = { Text("Reply in a friendly tone, keep it short") },
                    keyboardOptions = SentenceKeyboard,
                    minLines = 2,
                    modifier = Modifier.fillMaxWidth()
                )
                ExposedDropdownMenuBox(
                    expanded = modelExpanded,
                    onExpandedChange = { modelExpanded = it }
                ) {
                    OutlinedTextField(
                        value = model,
                        onValueChange = { model = it },
                        label = { Text("Model") },
                        trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = modelExpanded) },
                        singleLine = true,
                        modifier = Modifier.menuAnchor().fillMaxWidth()
                    )
                    ExposedDropdownMenu(
                        expanded = modelExpanded,
                        onDismissRequest = { modelExpanded = false }
                    ) {
                        GEMINI_MODELS.forEach { m ->
                            DropdownMenuItem(
                                text = { Text(m) },
                                onClick = { model = m; modelExpanded = false }
                            )
                        }
                    }
                }
                Hint("Busy or out of free quota? AI falls back to another Gemini model automatically. Test key checks only this one.")
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(
                        onClick = {
                            focusManager.clearFocus()
                            withKeyConsent {
                                vm.saveApiKey(apiKey); savedKey = apiKey.trim()
                                vm.saveSystemPrompt(systemPrompt)
                                vm.saveModel(model)
                                scope.launch { snackbar.showSnackbar("AI settings saved") }
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("Save") }
                    OutlinedButton(
                        onClick = {
                            focusManager.clearFocus()
                            withKeyConsent {
                                vm.saveApiKey(apiKey); savedKey = apiKey.trim()
                                vm.saveModel(model)
                                apiTestResult = null
                                apiTestLoading = true
                                scope.launch {
                                    val result = runCatching {
                                        geminiGenerate(apiKey.trim(), "", "Reply with only the word OK", model.trim())
                                    }
                                    apiTestLoading = false
                                    apiTestResult = result.getOrNull()
                                        ?.let { "✅ Works: $it" }
                                        ?: "❌ Error: ${result.exceptionOrNull()?.message}"
                                }
                            }
                        },
                        enabled = apiKey.isNotBlank() && !apiTestLoading,
                        modifier = Modifier.weight(1f)
                    ) {
                        if (apiTestLoading)
                            TypingDots(dot = 5.dp)
                        else
                            Text("Test key")
                    }
                }
                apiTestResult?.let {
                    Text(it, style = MaterialTheme.typography.bodySmall,
                        color = if (it.startsWith("✅")) Primary else MaterialTheme.colorScheme.error)
                }
            }

            // ── Backup ────────────────────────────────────────────────────────────────────
            EditorSection(Icons.Default.Backup, "BACKUP", Primary) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(
                        onClick = {
                            vm.exportBackup(includeKeyInBackup) { json ->
                                pendingExport = json; createDoc.launch("textfox-backup.json")
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(Icons.Default.Upload, null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text("Export")
                    }
                    OutlinedButton(
                        onClick = { openDoc.launch(arrayOf("application/json")) },
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(Icons.Default.Download, null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text("Import")
                    }
                }
                Hint("A JSON file with your macros, folders and settings. Import adds the macros from a backup or a shared file.")
                SwitchRow(
                    "Include API key in backup",
                    "Off by default — the backup file would then contain your Gemini key in plain text.",
                    includeKeyInBackup
                ) { includeKeyInBackup = it }
            }

            // ── Appearance ────────────────────────────────────────────────────────────────
            EditorSection(Icons.Default.Palette, "APPEARANCE", Primary) {
                // Label · slider · value on one line, rows packed tight.
                Column {
                    AppearanceSlider("Hue", "${BackgroundSetting.hue.toInt()}°",
                        BackgroundSetting.hue, 0f..360f) { BackgroundSetting.setHue(context, it) }
                    AppearanceSlider("Saturation", "${(BackgroundSetting.saturation * 100).toInt()}%",
                        BackgroundSetting.saturation, 0f..2f) { BackgroundSetting.setSaturation(context, it) }
                    AppearanceSlider("Brightness", "${(BackgroundSetting.brightness * 100).toInt()}%",
                        BackgroundSetting.brightness, 0.3f..1.6f) { BackgroundSetting.setBrightness(context, it) }
                    AppearanceSlider("Cards", "${(BackgroundSetting.cardOpacity * 100).toInt()}%",
                        BackgroundSetting.cardOpacity, 0f..1f) { BackgroundSetting.setCardOpacity(context, it) }
                }
            }

            if (license == LicenseStatus.Unlocked && BuildConfig.PAYWALL) LicenseSection(license, onUnlock)

            // The sign-off: the fox over the version line.
            Icon(
                painterResource(R.drawable.ic_stat_textfox), contentDescription = null, tint = FoxGreen,
                modifier = Modifier.align(Alignment.CenterHorizontally).padding(top = 8.dp).size(36.dp)
            )
            Row(
                modifier = Modifier
                    .align(Alignment.CenterHorizontally)
                    .clip(RoundedCornerShape(50))
                    .background(Color.Black.copy(alpha = 0.35f))
                    .padding(horizontal = 8.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Two links: the product site and the maker's site; the version between is plain text.
                fun open(url: String) = context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                Text(
                    "TextFox", color = Primary, fontSize = 13.sp,
                    modifier = Modifier.clickable { open("https://www.textfox.app") }
                        .padding(start = 8.dp, top = 8.dp, bottom = 8.dp)
                )
                Text(" ${BuildConfig.VERSION_NAME} · ", color = OnSurfaceVariant, fontSize = 13.sp, textAlign = TextAlign.Center)
                Text(
                    "kodekid.app", color = Primary, fontSize = 13.sp,
                    modifier = Modifier.clickable { open("https://www.kodekid.app") }
                        .padding(end = 8.dp, top = 8.dp, bottom = 8.dp)
                )
            }
        }
        // Above the keyboard if it is open, so "saved" / errors are never hidden behind it.
        SnackbarHost(snackbar, Modifier.align(Alignment.BottomCenter).imePadding())
    }

    if (showQuietStart) {
        val tps = rememberTimePickerState(
            initialHour = quietStart / 60, initialMinute = quietStart % 60, is24Hour = true
        )
        AlertDialog(
            onDismissRequest = { showQuietStart = false },
            confirmButton = {
                TextButton(onClick = {
                    quietStart = tps.hour * 60 + tps.minute
                    AppSettings.setQuietWindow(context, quietStart, quietEnd)
                    showQuietStart = false
                }) { Text("OK") }
            },
            dismissButton = { TextButton(onClick = { showQuietStart = false }) { Text("Cancel") } },
            text = { TimePicker(state = tps) }
        )
    }
    if (showQuietEnd) {
        val tps = rememberTimePickerState(
            initialHour = quietEnd / 60, initialMinute = quietEnd % 60, is24Hour = true
        )
        AlertDialog(
            onDismissRequest = { showQuietEnd = false },
            confirmButton = {
                TextButton(onClick = {
                    quietEnd = tps.hour * 60 + tps.minute
                    AppSettings.setQuietWindow(context, quietStart, quietEnd)
                    showQuietEnd = false
                }) { Text("OK") }
            },
            dismissButton = { TextButton(onClick = { showQuietEnd = false }) { Text("Cancel") } },
            text = { TimePicker(state = tps) }
        )
    }
}

@Composable
private fun AppearanceSlider(
    label: String,
    valueText: String,
    value: Float,
    range: ClosedFloatingPointRange<Float>,
    onChange: (Float) -> Unit
) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(label, color = OnSurface, fontSize = 14.sp, modifier = Modifier.width(92.dp))
        Slider(
            value = value,
            onValueChange = onChange,
            valueRange = range,
            modifier = Modifier.weight(1f).height(36.dp)
        )
        Text(
            valueText, color = OnSurfaceVariant, fontSize = 13.sp, textAlign = TextAlign.End,
            modifier = Modifier.width(48.dp)
        )
    }
}

/** A tappable row that opens another screen or page: icon, title, explanation, chevron. */
@Composable
private fun NavRow(icon: ImageVector, title: String, subtitle: String, onClick: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .padding(vertical = 10.dp, horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            Modifier.size(36.dp).clip(CircleShape).background(Primary.copy(alpha = 0.14f)),
            contentAlignment = Alignment.Center
        ) { Icon(icon, null, tint = Primary, modifier = Modifier.size(19.dp)) }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text(title, color = OnSurface, style = MaterialTheme.typography.bodyLarge)
            Hint(subtitle)
        }
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = OnSurfaceVariant)
    }
}

/** Trial days left and the unlock button; a short thank-you once bought. */
@Composable
private fun LicenseSection(status: LicenseStatus, onUnlock: () -> Unit) {
    val expired = status == LicenseStatus.Expired
    EditorSection(ImageVector.vectorResource(R.drawable.ic_stat_textfox), "TEXTFOX", if (expired) ErrorRed else Primary, trailing = {
        Text(
            when (status) {
                is LicenseStatus.Trial -> if (status.daysLeft == 0) "Trial · last day" else "Trial · ${status.daysLeft} ${if (status.daysLeft == 1) "day" else "days"} left"
                LicenseStatus.Expired -> "Trial ended"
                LicenseStatus.Unlocked -> "Unlocked"
            },
            color = if (expired) ErrorRed else Primary,
            style = MaterialTheme.typography.labelMedium
        )
    }) {
        when (status) {
            LicenseStatus.Unlocked -> Hint("Thank you for supporting TextFox. Every feature and future update is yours.")
            else -> {
                Hint(
                    if (expired) "Your macros are paused. Unlock TextFox once and they start running again. Nothing is lost."
                    else "Free for $TRIAL_DAYS days, then a one-time purchase keeps your macros running. No subscription."
                )
                Button(onClick = onUnlock, modifier = Modifier.fillMaxWidth()) { Text(unlockLabel()) }
            }
        }
    }
}

/** A numbered how-to line in the widget card. */
@Composable
private fun WidgetStep(n: Int, text: String) {
    Row {
        Text(
            "$n", fontFamily = JetBrainsMono, fontSize = 13.sp, color = Primary,
            modifier = Modifier.width(22.dp)
        )
        Text(text, color = OnSurface, style = MaterialTheme.typography.bodyMedium)
    }
}

/** Asks the launcher to place a macro button. Once it's placed, the macro picker opens for the new
 *  widget (the system fills in its id) — launchers don't all open a pinned widget's configure screen. */
private fun pinMacroWidget(context: Context) {
    val pick = PendingIntent.getActivity(
        context, 0, Intent(context, MacroWidgetConfigActivity::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
    )
    AppWidgetManager.getInstance(context)
        .requestPinAppWidget(ComponentName(context, MacroWidgetProvider::class.java), null, pick)
}

/** One end of the quiet-hours window: big mono time, tap to change — like the editor's time. */
@Composable
private fun TimeTile(label: String, time: String, modifier: Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Column(
        modifier
            .clip(shape)
            .background(Color.White.copy(alpha = 0.04f))
            .border(1.dp, Color.White.copy(alpha = 0.08f), shape)
            .clickable(onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 10.dp)
    ) {
        Text(label, fontFamily = JetBrainsMono, fontSize = 11.sp, letterSpacing = 1.5.sp, color = OnSurfaceVariant)
        Text(time, fontFamily = JetBrainsMono, fontWeight = FontWeight.Medium, fontSize = 28.sp, color = Color.White)
        Text("Tap to change", color = Primary, style = MaterialTheme.typography.labelSmall)
    }
}

