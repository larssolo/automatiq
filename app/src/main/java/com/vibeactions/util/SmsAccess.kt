package com.vibeactions.util

import android.content.Context
import com.vibeactions.domain.model.ActionType
import com.vibeactions.domain.model.Macro
import com.vibeactions.domain.model.TriggerType

/**
 * Whether the user's macros use text messages at all. TextFox asks for SMS access in context: when
 * the first macro that sends or reacts to texts is saved, not up front. Phone setup lists the SMS
 * step only once such a macro exists (or the access is already granted), so someone who automates
 * sound mode, reminders and webhooks is never asked for it.
 */
object SmsAccess {
    private const val PREFS = "sms_access"
    private const val KEY_USED = "used"

    /** True when the macro sends a text or is triggered by one. */
    fun needs(macro: Macro) =
        macro.actionType == ActionType.SMS || macro.triggerType == TriggerType.INCOMING

    fun used(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(KEY_USED, false)

    fun markUsed(context: Context) = setUsed(context, true)

    fun setUsed(context: Context, used: Boolean) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_USED, false) != used) prefs.edit().putBoolean(KEY_USED, used).apply()
    }
}
