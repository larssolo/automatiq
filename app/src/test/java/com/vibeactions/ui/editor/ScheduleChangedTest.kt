package com.vibeactions.ui.editor

import com.vibeactions.domain.model.Macro
import com.vibeactions.domain.model.TriggerType
import com.vibeactions.util.consumedFireStampForNewMacro
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDateTime

class ScheduleChangedTest {
    private val night = Macro(
        id = "m", name = "Night mode", triggerType = TriggerType.SCHEDULED, scheduledTime = "22:00",
        recipients = emptyList(), messageBody = ""
    )

    @Test fun renameOrColour_isNotAScheduleChange() {
        assertFalse(scheduleChanged(night, night.copy(name = "Bedtime", cardColor = 1L)))
    }

    @Test fun newTimeOrDays_isAScheduleChange() {
        assertTrue(scheduleChanged(night, night.copy(scheduledTime = "23:25")))
        assertTrue(scheduleChanged(night, night.copy(daysOfWeek = setOf(1, 2, 3))))
        assertTrue(scheduleChanged(night, night.copy(weekInterval = 2)))
        assertTrue(scheduleChanged(night, night.copy(repeatDaily = false)))
    }

    @Test fun editedToLaterToday_runsToday_editedToEarlier_waitsForTomorrow() {
        // Created at 23:07 for 22:00: today's run is consumed. Moved to 23:25, the stamp is
        // decided again: nothing consumed, so it runs at 23:25 as "Next run · today 23:25" says.
        val now = LocalDateTime.of(2026, 12, 5, 23, 24)
        assertNotNull(consumedFireStampForNewMacro("22:00", night.daysOfWeek, now = now.minusMinutes(17)))
        assertNull(consumedFireStampForNewMacro("23:25", night.daysOfWeek, now = now))
        assertNotNull(consumedFireStampForNewMacro("23:00", night.daysOfWeek, now = now))
    }
}
