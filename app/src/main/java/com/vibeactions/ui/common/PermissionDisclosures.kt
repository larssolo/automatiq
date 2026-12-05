package com.vibeactions.ui.common

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.DialogProperties
import com.vibeactions.ui.theme.OnSurfaceVariant

/*
 * Prominent disclosures for Google Play's SMS and Call Log permission policy. Shown INSIDE the app
 * right before Android's own permission dialog, in plain words: what is accessed, what for, and
 * that it isn't sold or shared. Only "Continue" counts as consent; Back, a tap outside or "Not now"
 * all mean no, and the system dialog is then not shown.
 */

@Composable
private fun PermissionDisclosureDialog(
    title: String,
    intro: String,
    points: List<String>,
    dataUse: String,
    onContinue: () -> Unit,
    onDecline: () -> Unit
) {
    AlertDialog(
        onDismissRequest = onDecline,
        properties = DialogProperties(dismissOnClickOutside = false),
        title = { Text(title) },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(intro)
                points.forEach { Text("• $it") }
                Text("How your data is used", fontWeight = FontWeight.Medium)
                Text(dataUse)
                Text(
                    "Next, Android will ask you to allow this.",
                    color = OnSurfaceVariant, fontSize = 13.sp
                )
            }
        },
        confirmButton = { Button(onClick = onContinue) { Text("Continue") } },
        dismissButton = { TextButton(onClick = onDecline) { Text("Not now") } }
    )
}

/** Shown before the SEND_SMS + RECEIVE_SMS request. */
@Composable
fun SmsDisclosureDialog(onContinue: () -> Unit, onDecline: () -> Unit) {
    PermissionDisclosureDialog(
        title = "Allow TextFox to use text messages?",
        intro = "TextFox is a phone-automation app. You build macros: a trigger you choose and an " +
            "action your phone then performs. Text-message macros need two permissions:",
        points = listOf(
            "Send SMS: sends the message you wrote to the recipients you picked, or replies to " +
                "the sender of a text that matches your rule.",
            "Receive SMS: checks each new incoming text against the sender or keyword you set, " +
                "so your macro can run."
        ),
        dataUse = "Texts are handled on your phone to run your own macros. TextFox does not read " +
            "your old messages and does not sell or share texts. The one exception is the optional " +
            "AI reply: only if you add your own Gemini key and agree, the incoming text you are " +
            "replying to is sent to Google to write the reply.",
        onContinue = onContinue,
        onDecline = onDecline
    )
}

/** Shown before the READ_PHONE_STATE + READ_CALL_LOG request for the "Missed call" trigger. */
@Composable
fun CallLogDisclosureDialog(onContinue: () -> Unit, onDecline: () -> Unit) {
    PermissionDisclosureDialog(
        title = "Allow TextFox to see missed calls?",
        intro = "The \"Missed call\" trigger runs your macro when a call rings and you could not " +
            "answer: show a reminder, switch the sound mode, or text the caller back. For that, " +
            "TextFox needs two permissions:",
        points = listOf(
            "Phone state: lets TextFox notice that a call rang and was not answered.",
            "Call log access: Android only hands an app the caller's number through this " +
                "permission. TextFox uses that one number to check the caller you set and, if " +
                "the macro replies by SMS, to text that caller."
        ),
        dataUse = "TextFox never reads your call history. The caller's number is used only to run " +
            "your macro, and is not uploaded, sold or shared. Everything happens on your phone.",
        onContinue = onContinue,
        onDecline = onDecline
    )
}
