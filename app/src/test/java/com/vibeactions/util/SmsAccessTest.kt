package com.vibeactions.util

import com.vibeactions.domain.model.ActionType
import com.vibeactions.domain.model.Macro
import com.vibeactions.domain.model.TriggerType
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SmsAccessTest {
    private fun macro(trigger: TriggerType, action: ActionType) = Macro(
        id = "m", name = "M", triggerType = trigger, scheduledTime = null,
        recipients = emptyList(), messageBody = "", actionType = action
    )

    @Test fun noTextMacros_hidesBothSmsSteps() {
        // A fresh install, or a phone that only automates sound mode, reminders and webhooks:
        // neither Android's SMS step nor Xiaomi's own SMS gate is listed.
        assertFalse(SmsAccess.stepShown("sms", inUse = false))
        assertFalse(SmsAccess.stepShown("xiaomi_perms", inUse = false))
    }

    @Test fun textMacros_showBothSmsSteps() {
        assertTrue(SmsAccess.stepShown("sms", inUse = true))
        assertTrue(SmsAccess.stepShown("xiaomi_perms", inUse = true))
    }

    @Test fun otherSteps_alwaysShown() {
        for (id in listOf("notifications", "exact_alarm", "battery", "xiaomi_autostart")) {
            assertTrue(id, SmsAccess.stepShown(id, inUse = false))
            assertTrue(id, SmsAccess.stepShown(id, inUse = true))
        }
    }

    @Test fun needs_onlyMacrosThatSendOrReactToTexts() {
        assertTrue(SmsAccess.needs(macro(TriggerType.SCHEDULED, ActionType.SMS)))
        assertTrue(SmsAccess.needs(macro(TriggerType.INCOMING, ActionType.SOUND)))
        assertTrue(SmsAccess.needs(macro(TriggerType.MISSED_CALL, ActionType.SMS)))
        assertFalse(SmsAccess.needs(macro(TriggerType.MISSED_CALL, ActionType.REMINDER)))
        assertFalse(SmsAccess.needs(macro(TriggerType.SCHEDULED, ActionType.SOUND)))
        assertFalse(SmsAccess.needs(macro(TriggerType.BLUETOOTH, ActionType.WEBHOOK)))
    }
}
