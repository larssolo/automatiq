package com.vibeactions.ui.common

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.LocalIndication
import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.DragHandle
import androidx.compose.material.icons.filled.Folder
import androidx.compose.material.icons.filled.FolderOff
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Send
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.DpOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.vibeactions.domain.model.ActionType
import com.vibeactions.scheduler.MacroActionRunner
import com.vibeactions.domain.model.GeofenceTransition
import com.vibeactions.domain.model.Macro
import com.vibeactions.domain.model.TriggerType
import com.vibeactions.ui.theme.*
import com.vibeactions.util.accentColorFor
import com.vibeactions.util.formatRecurrence
import com.vibeactions.util.maskPhone
import com.vibeactions.util.formatNextFire
import com.vibeactions.util.nextFireAt
import androidx.compose.runtime.produceState
import com.vibeactions.ui.editor.actionIcon
import com.vibeactions.ui.editor.triggerIcon

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun MacroCard(
    macro: Macro,
    onClick: () -> Unit,
    onDelete: () -> Unit,
    onCopy: () -> Unit,
    onSend: () -> Unit,
    onToggle: (Boolean) -> Unit,
    veinColor: Color? = null,
    onMoveToFolder: (() -> Unit)? = null,
    onMoveToRoot: (() -> Unit)? = null,
    modifier: Modifier = Modifier,
    dragHandleModifier: Modifier = Modifier
) {
    val accent = Color(accentColorFor(macro))
    var menuExpanded by remember { mutableStateOf(false) }

    // Organic press physics: the card gives slightly under the finger and springs back.
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val pressScale by animateFloatAsState(
        targetValue = if (pressed) 0.965f else 1f,
        animationSpec = spring(dampingRatio = 0.45f, stiffness = 420f),
        label = "cardPress"
    )

    Row(
        modifier
            .fillMaxWidth()
            .height(76.dp)
            .graphicsLayer { scaleX = pressScale; scaleY = pressScale }
            .clip(LeafShape)
            .background(Surface.copy(alpha = BackgroundSetting.cardOpacity))
            // Accent light falls off across the card instead of tinting it flat.
            .background(
                Brush.horizontalGradient(
                    listOf(accent.copy(alpha = 0.13f), accent.copy(alpha = 0.02f))
                )
            )
            .combinedClickable(
                interactionSource = interaction,
                indication = LocalIndication.current,
                onClick = onClick,
                onLongClick = { menuExpanded = true }
            )
    ) {
        // The vein: a living accent edge that breathes while the macro is armed. A folder's
        // color (veinColor) overrides the macro's own accent when the macro is a member.
        val vein = breathingVeinColor(veinColor ?: accent, macro.enabled)
        Box(
            Modifier
                .width(4.dp)
                .fillMaxHeight()
                .background(vein)
        )
        // What kind of macro this is, at a glance: the trigger's icon in the macro's colour.
        Box(
            Modifier
                .padding(start = 12.dp)
                .align(Alignment.CenterVertically)
                .size(38.dp)
                .alpha(if (macro.enabled) 1f else 0.5f)
                .clip(androidx.compose.foundation.shape.CircleShape)
                .background(accent.copy(alpha = 0.18f)),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                if (macro.triggerType == TriggerType.MANUAL || macro.actionType == ActionType.SMS ||
                    macro.triggerType == TriggerType.INCOMING || macro.triggerType == TriggerType.MISSED_CALL)
                    triggerIcon(macro.triggerType) else actionIcon(macro.actionType),
                contentDescription = null, tint = accent, modifier = Modifier.size(20.dp)
            )
        }
        Column(
            Modifier
                .weight(1f)
                .fillMaxHeight()
                .padding(horizontal = 12.dp)
                // Disabled macros read as visibly "off" even before the switch is noticed.
                .alpha(if (macro.enabled) 1f else 0.5f),
            verticalArrangement = Arrangement.Center
        ) {
            Text(
                macro.name,
                fontFamily = DmSans,
                fontWeight = FontWeight.SemiBold,
                color = OnSurface,
                fontSize = 16.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            Spacer(Modifier.height(3.dp))
            Text(
                compactSummary(macro),
                color = OnSurfaceVariant,
                fontSize = 12.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )            // When an armed schedule runs next, so the user can check their settings at a glance.
            if (macro.triggerType == TriggerType.SCHEDULED && macro.enabled) NextRunLine(macro)
        }
        // AI badge for any macro whose text Gemini writes: auto-replies and scheduled variations.
        if (macro.aiReplyEnabled) {
            // Fixed-width slot: every right-side action mark (AI badge, on/off switch) sits in a
            // 44dp slot so they share one trailing edge across all cards.
            Box(Modifier.width(44.dp).fillMaxHeight(), contentAlignment = Alignment.Center) {
                Surface(color = accent.copy(alpha = 0.2f), shape = RoundedCornerShape(4.dp)) {
                    Text(
                        "AI",
                        color = accent,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                    )
                }
            }
        }
        // Primary on/off control, in the trailing action slot (formerly the one-tap send
        // button — manual send moved into the long-press menu): the same green/amber switch
        // language used in Settings and the editor, so a macro's armed state reads at a glance.
        Box(Modifier.width(44.dp).fillMaxHeight(), contentAlignment = Alignment.Center) {
            ThemedSwitch(
                checked = macro.enabled,
                onCheckedChange = onToggle,
                width = 40.dp,
                height = 22.dp
            )
        }
        // Air between the action mark and the drag handle's lines.
        Spacer(Modifier.width(10.dp))
        // Drag handle for reordering (long-press is now reserved for the actions menu).
        Box(
            Modifier.fillMaxHeight().padding(end = 4.dp),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                Icons.Default.DragHandle,
                contentDescription = "Reorder",
                tint = OnSurfaceVariant.copy(alpha = 0.45f),
                modifier = dragHandleModifier.padding(6.dp)
            )
        }

        // Long-press actions menu. Anchored to the card row; box keeps it positioned at the start.
        Box {
            DropdownMenu(
                expanded = menuExpanded,
                onDismissRequest = { menuExpanded = false },
                offset = DpOffset(x = (-45).dp, y = 0.dp)
            ) {
                DropdownMenuItem(
                    text = { Text("Delete") },
                    leadingIcon = { Icon(Icons.Default.Delete, contentDescription = null) },
                    onClick = { menuExpanded = false; onDelete() }
                )
                DropdownMenuItem(
                    text = { Text("Copy") },
                    leadingIcon = { Icon(Icons.Default.ContentCopy, contentDescription = null) },
                    onClick = { menuExpanded = false; onCopy() }
                )
                DropdownMenuItem(
                    text = { Text(if (macro.actionType == ActionType.SMS) "Send now" else "Run now") },
                    leadingIcon = { Icon(Icons.Default.Send, contentDescription = null) },
                    onClick = { menuExpanded = false; onSend() }
                )
                if (onMoveToFolder != null) DropdownMenuItem(
                    text = { Text("Move to folder…") },
                    leadingIcon = { Icon(Icons.Default.Folder, contentDescription = null) },
                    onClick = { menuExpanded = false; onMoveToFolder() }
                )
                if (onMoveToRoot != null) DropdownMenuItem(
                    text = { Text("Move to root") },
                    leadingIcon = { Icon(Icons.Default.FolderOff, contentDescription = null) },
                    onClick = { menuExpanded = false; onMoveToRoot() }
                )
                DropdownMenuItem(
                    text = { Text(if (macro.enabled) "Disable" else "Enable") },
                    leadingIcon = {
                        Icon(
                            if (macro.enabled) Icons.Default.Pause else Icons.Default.PlayArrow,
                            contentDescription = null
                        )
                    },
                    onClick = { menuExpanded = false; onToggle(!macro.enabled) }
                )
            }
        }
    }
}


/** Trigger summary plus, for non-SMS macros, what they do (e.g. "08:00 · Weekdays · Silent"). */
internal fun compactSummary(macro: Macro): String {
    val action = when (macro.actionType) {
        ActionType.SMS -> null
        ActionType.SOUND -> MacroActionRunner.soundModeLabel(macro.soundMode)
        ActionType.REMINDER -> "Reminder"
        ActionType.WEBHOOK -> "Webhook"
    }
    val trigger = triggerSummary(macro)
    return if (action == null) trigger else "$trigger · $action"
}

private val ShortDateFmt = java.time.format.DateTimeFormatter.ofPattern("EEE d MMM", java.util.Locale.ENGLISH)
private val ShortDateYearFmt = java.time.format.DateTimeFormatter.ofPattern("EEE d MMM yyyy", java.util.Locale.ENGLISH)

/** "Wed 21 Oct"; the year is only added when it isn't this year. */
private fun shortDate(epochDay: Long): String {
    val date = java.time.LocalDate.ofEpochDay(epochDay)
    val fmt = if (date.year == java.time.LocalDate.now().year) ShortDateFmt else ShortDateYearFmt
    return date.format(fmt)
}

private fun triggerSummary(macro: Macro): String = when (macro.triggerType) {
    TriggerType.SCHEDULED -> buildString {
        append(macro.scheduledTime ?: "--:--")
        // A one-off (repeatDaily=false) shows its single date; recurring shows its weekday rhythm.
        if (!macro.repeatDaily) {
            val day = macro.anchorEpochDay ?: macro.validUntilEpochDay
            append(" · ${day?.let { "${shortDate(it)} (once)" } ?: "once"}")
        } else {
            val days = formatRecurrence(macro.daysOfWeek, macro.weekInterval, macro.randomDaysMin, macro.randomDaysMax)
            if (days.isNotBlank()) append(" · $days")
        }
    }
    TriggerType.INCOMING -> buildString {
        append(if (macro.actionType == ActionType.SMS) "Auto-reply" else "Incoming SMS")
        if (!macro.matchSender.isNullOrBlank()) append(" · ${maskPhone(macro.matchSender)}")
    }
    TriggerType.LOCATION -> buildString {
        append(if (macro.geofenceTransition == GeofenceTransition.EXIT) "On departure" else "On arrival")
        macro.radiusMeters?.let { append(" · ${it.toInt()} m") }
    }
    TriggerType.MANUAL -> "Manual trigger"
    TriggerType.MISSED_CALL -> buildString {
        append("Missed call")
        if (!macro.matchSender.isNullOrBlank()) append(" · ${maskPhone(macro.matchSender)}")
    }
    TriggerType.CHARGING -> if (macro.triggerOnConnect) "When plugged in" else "When unplugged"
    TriggerType.BLUETOOTH -> buildString {
        append(if (macro.triggerOnConnect) "BT connect" else "BT disconnect")
        macro.triggerTargetLabel?.takeIf { it.isNotBlank() }?.let { append(" · $it") }
    }
    TriggerType.WIFI -> buildString {
        append(if (macro.triggerOnConnect) "Wi-Fi connect" else "Wi-Fi disconnect")
        macro.triggerTargetLabel?.takeIf { it.isNotBlank() }?.let { append(" · $it") }
    }
}

/** "▸ Next today 14:55" under a scheduled macro, or "No more runs" once its end date has passed.
 *  Re-reads the clock on each minute so "today"/"tomorrow" and the next run roll over by
 *  themselves while the list is open. */
@Composable
private fun NextRunLine(macro: Macro) {
    val now by produceState(java.time.LocalDateTime.now(), macro) {
        while (true) {
            kotlinx.coroutines.delay(60_000 - System.currentTimeMillis() % 60_000)
            value = java.time.LocalDateTime.now()
        }
    }
    val next = remember(macro, now) { macro.nextFireAt(now) }
    Spacer(Modifier.height(2.dp))
    Text(
        if (next != null) "▸ Next ${formatNextFire(next, now)}" else "No more runs",
        color = if (next != null) Primary else Amber,
        fontFamily = JetBrainsMono,
        fontSize = 11.sp,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis
    )
}

