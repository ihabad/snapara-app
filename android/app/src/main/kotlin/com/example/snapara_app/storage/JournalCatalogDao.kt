package com.example.snapara_app.storage

import android.database.Cursor
import net.zetetic.database.sqlcipher.SQLiteDatabase
import org.json.JSONArray
import org.json.JSONObject

internal object JournalCatalogDao {
    private val goalTypes = setOf("strength", "endurance", "wellness", "fitness", "recovery", "custom")
    private val mealSlots = setOf("breakfast", "lunch", "dinner", "snack", "other")
    private val activityTypes = setOf("walk", "run", "strength", "mobility", "cycling", "other")
    private val standardMetrics = setOf(
        "height",
        "waist",
        "chest",
        "hips",
        "shoulders",
        "upper_arm_left",
        "upper_arm_right",
        "forearm_left",
        "forearm_right",
        "thigh_left",
        "thigh_right",
        "calf_left",
        "calf_right",
        "neck",
    )
    private val customMetricRegex = Regex("custom:[A-Za-z0-9 _-]{1,32}")
    private val derivativeKinds = setOf("archive_thumb", "aligned", "thumb")
    private val timelineEventTypes = setOf(
        "journey_started",
        "photo",
        "nutrition",
        "sleep",
        "activity",
        "habit",
        "weight",
        "measurement",
    )
    private val sha256Hex = Regex("[0-9a-f]{64}")
    private const val maxTimestampMs = 4102444800000L

    private fun requireOpaque(id: String): String =
        id.takeIf { opaqueId.matches(it) } ?: fail("missing")

    private fun requireJourneyExists(db: SQLiteDatabase, journeyId: String): String {
        val cleanId = requireOpaque(journeyId)
        db.rawQuery("SELECT 1 FROM journeys WHERE id=? LIMIT 1", arrayOf(cleanId)).use { cursor ->
            if (!cursor.moveToFirst()) fail("missing")
        }
        return cleanId
    }

    private fun requireTimestamp(value: Long): Long =
        value.takeIf { it in 1L..maxTimestampMs } ?: fail("invalidMedia")

    private fun cleanText(value: String, maxLen: Int, allowEmpty: Boolean = false): String {
        val trimmed = value.trim()
        if ((!allowEmpty && trimmed.isEmpty()) || trimmed.length > maxLen) fail("invalidMedia")
        return trimmed
    }

    private fun cleanNote(note: String?): String? {
        if (note == null) return null
        val trimmed = note.trim()
        if (trimmed.isEmpty()) return null
        if (trimmed.length > 500) fail("invalidMedia")
        return trimmed
    }

    private fun requireMetric(metric: String): String {
        val trimmed = metric.trim()
        if (trimmed !in standardMetrics && !customMetricRegex.matches(trimmed)) fail("invalidMedia")
        return trimmed
    }

    private fun activeJourneyCount(db: SQLiteDatabase): Int =
        db.rawQuery("SELECT COUNT(*) FROM journeys WHERE archived=0", null).use { cursor ->
            if (cursor.moveToFirst()) cursor.getInt(0) else 0
        }

    // -------------------------------------------------------------------------
    // Journeys
    // -------------------------------------------------------------------------

    fun listJourneys(db: SQLiteDatabase, includeArchived: Boolean): List<Map<String, Any?>> {
        val filter = if (includeArchived) "" else "WHERE archived=0 "
        return db.rawQuery(
            "SELECT id,title,goal_type,started_at,duration_days,created_at,updated_at,archived " +
                "FROM journeys ${filter}ORDER BY archived ASC, updated_at DESC",
            null,
        ).use { cursor ->
            buildList { while (cursor.moveToNext()) add(readJourneyRow(cursor)) }
        }
    }

    fun getJourney(db: SQLiteDatabase, journeyId: String): Map<String, Any?>? {
        val cleanId = requireOpaque(journeyId)
        return db.rawQuery(
            "SELECT id,title,goal_type,started_at,duration_days,created_at,updated_at,archived " +
                "FROM journeys WHERE id=? LIMIT 1",
            arrayOf(cleanId),
        ).use { cursor ->
            if (cursor.moveToFirst()) readJourneyRow(cursor) else null
        }
    }

    fun createJourney(
        db: SQLiteDatabase,
        title: String,
        goalType: String,
        startedAt: Long,
        durationDays: Int?,
        enforceSingleActive: Boolean,
    ): Map<String, Any?> {
        val cleanTitle = cleanText(title, 80)
        if (goalType !in goalTypes) fail("invalidMedia")
        val cleanStarted = requireTimestamp(startedAt)
        if (durationDays != null && durationDays !in 1..3650) fail("invalidMedia")
        val now = System.currentTimeMillis()
        val id = newOpaqueId()
        MediaCatalog.transaction(db) {
            if (enforceSingleActive && activeJourneyCount(db) >= 1) fail("limit")
            db.execSQL(
                "INSERT INTO journeys(id,title,goal_type,started_at,duration_days,created_at,updated_at,archived) " +
                    "VALUES(?,?,?,?,?,?,?,0)",
                arrayOf<Any?>(id, cleanTitle, goalType, cleanStarted, durationDays, now, now),
            )
            syncTimelineEvent(
                db = db,
                journeyId = id,
                eventType = "journey_started",
                occurredAt = cleanStarted,
                referenceId = id,
                summary = cleanTitle,
                createdAt = now,
            )
        }
        return getJourney(db, id) ?: fail("recovery")
    }

    fun updateJourney(
        db: SQLiteDatabase,
        id: String,
        title: String,
        goalType: String,
        durationDays: Int?,
    ): Map<String, Any?> {
        val cleanId = requireJourneyExists(db, id)
        val cleanTitle = cleanText(title, 80)
        if (goalType !in goalTypes) fail("invalidMedia")
        if (durationDays != null && durationDays !in 1..3650) fail("invalidMedia")
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            db.execSQL(
                "UPDATE journeys SET title=?, goal_type=?, duration_days=?, updated_at=? WHERE id=?",
                arrayOf<Any?>(cleanTitle, goalType, durationDays, now, cleanId),
            )
            db.execSQL(
                "UPDATE timeline_events SET summary=? WHERE journey_id=? AND event_type='journey_started' AND reference_id=?",
                arrayOf<Any?>(cleanTitle, cleanId, cleanId),
            )
        }
        return getJourney(db, cleanId) ?: fail("missing")
    }

    fun setJourneyArchived(
        db: SQLiteDatabase,
        id: String,
        archived: Boolean,
        enforceSingleActive: Boolean,
    ): Map<String, Any?> {
        val cleanId = requireJourneyExists(db, id)
        val current = getJourney(db, cleanId) ?: fail("missing")
        val currentlyArchived = current["archived"] == true
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (!archived && currentlyArchived && enforceSingleActive && activeJourneyCount(db) >= 1) {
                fail("limit")
            }
            db.execSQL(
                "UPDATE journeys SET archived=?, updated_at=? WHERE id=?",
                arrayOf<Any?>(if (archived) 1 else 0, now, cleanId),
            )
        }
        return getJourney(db, cleanId) ?: fail("missing")
    }

    private fun readJourneyRow(cursor: Cursor): Map<String, Any?> {
        val duration = if (cursor.isNull(4)) null else cursor.getInt(4)
        return mapOf(
            "id" to cursor.getString(0),
            "title" to cursor.getString(1),
            "goalType" to cursor.getString(2),
            "startedAt" to cursor.getLong(3),
            "durationDays" to duration,
            "createdAt" to cursor.getLong(5),
            "updatedAt" to cursor.getLong(6),
            "archived" to (cursor.getInt(7) == 1),
        )
    }

    // -------------------------------------------------------------------------
    // Unified Timeline & Today
    // -------------------------------------------------------------------------

    private fun syncTimelineEvent(
        db: SQLiteDatabase,
        journeyId: String,
        eventType: String,
        occurredAt: Long,
        referenceId: String,
        summary: String?,
        createdAt: Long,
        mediaId: String? = null,
    ) {
        db.execSQL(
            "DELETE FROM timeline_events WHERE journey_id=? AND event_type=? AND reference_id=?",
            arrayOf<Any?>(journeyId, eventType, referenceId),
        )
        db.execSQL(
            "INSERT INTO timeline_events(id,journey_id,event_type,occurred_at,media_id,reference_id,summary,created_at) " +
                "VALUES(?,?,?,?,?,?,?,?)",
            arrayOf<Any?>(
                newOpaqueId(),
                journeyId,
                eventType,
                occurredAt,
                mediaId,
                referenceId,
                summary,
                createdAt,
            ),
        )
    }

    private fun deleteTimelineEventByRef(db: SQLiteDatabase, eventType: String, referenceId: String) {
        db.execSQL(
            "DELETE FROM timeline_events WHERE event_type=? AND reference_id=?",
            arrayOf<Any?>(eventType, referenceId),
        )
    }

    fun listTimelineEvents(
        db: SQLiteDatabase,
        journeyId: String,
        rangeStartMs: Long,
        rangeEndMs: Long,
        limit: Int,
        offset: Int,
    ): List<Map<String, Any?>> {
        val cleanId = requireOpaque(journeyId)
        if (limit !in 1..200 || offset !in 0..100_000) fail("invalidMedia")
        return db.rawQuery(
            "SELECT id,journey_id,event_type,occurred_at,media_id,reference_id,summary,created_at " +
                "FROM timeline_events WHERE journey_id=? AND occurred_at>=? AND occurred_at<? " +
                "AND (media_id IS NULL OR NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=timeline_events.media_id)) " +
                "ORDER BY occurred_at DESC, created_at DESC LIMIT ? OFFSET ?",
            arrayOf(cleanId, rangeStartMs.toString(), rangeEndMs.toString(), limit.toString(), offset.toString()),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "eventType" to cursor.getString(2),
                            "occurredAt" to cursor.getLong(3),
                            "mediaId" to if (cursor.isNull(4)) null else cursor.getString(4),
                            "referenceId" to if (cursor.isNull(5)) null else cursor.getString(5),
                            "summary" to if (cursor.isNull(6)) null else cursor.getString(6),
                            "createdAt" to cursor.getLong(7),
                        ),
                    )
                }
            }
        }
    }

    fun loadTodaySummary(
        db: SQLiteDatabase,
        journeyId: String?,
        dayStartMs: Long,
        dayEndMs: Long,
    ): Map<String, Any?> {
        val journey = if (journeyId != null) {
            getJourney(db, journeyId)
        } else {
            listJourneys(db, includeArchived = false).firstOrNull()
        }
        if (journey == null) {
            return mapOf(
                "journey" to null,
                "events" to emptyList<Map<String, Any?>>(),
                "photoCount" to 0,
                "activeDays" to 0,
            )
        }
        val activeId = journey["id"] as String
        val events = listTimelineEvents(db, activeId, dayStartMs, dayEndMs, 100, 0)
        val photoCount = db.rawQuery(
            "SELECT COUNT(*) FROM capture_details c JOIN media m ON m.id=c.original " +
                "WHERE c.journey=? AND m.pending=0 AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id)",
            arrayOf(activeId),
        ).use { cursor -> if (cursor.moveToFirst()) cursor.getInt(0) else 0 }
        val dayStrings = db.rawQuery(
            "SELECT DISTINCT date(occurred_at / 1000, 'unixepoch', 'localtime') FROM timeline_events " +
                "WHERE journey_id=? AND (media_id IS NULL OR NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=timeline_events.media_id))",
            arrayOf(activeId),
        ).use { cursor ->
            buildSet {
                while (cursor.moveToNext()) {
                    cursor.getString(0)?.let { add(it) }
                }
            }
        }
        val activeDays = dayStrings.size
        val streakDays = computeConsecutiveStreak(dayStrings, dayStartMs)
        return mapOf(
            "journey" to journey,
            "events" to events,
            "photoCount" to photoCount,
            "activeDays" to activeDays,
            "streakDays" to streakDays,
        )
    }

    private fun computeConsecutiveStreak(days: Set<String>, anchorDayStartMs: Long): Int {
        if (days.isEmpty()) return 0
        val fmt = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US)
        val cal = java.util.Calendar.getInstance().apply { timeInMillis = anchorDayStartMs }
        var key = fmt.format(cal.time)
        if (!days.contains(key)) {
            cal.add(java.util.Calendar.DAY_OF_YEAR, -1)
            key = fmt.format(cal.time)
            if (!days.contains(key)) return 0
        }
        var streak = 0
        while (days.contains(key)) {
            streak++
            cal.add(java.util.Calendar.DAY_OF_YEAR, -1)
            key = fmt.format(cal.time)
        }
        return streak
    }

    // -------------------------------------------------------------------------
    // Lifestyle (Nutrition, Sleep, Activity, Habits)
    // -------------------------------------------------------------------------

    fun listLifestyleDay(
        db: SQLiteDatabase,
        journeyId: String,
        dayStartMs: Long,
        dayEndMs: Long,
    ): Map<String, Any?> {
        val cleanId = requireJourneyExists(db, journeyId)
        val nutrition = db.rawQuery(
            "SELECT id,journey_id,logged_at,meal_slot,calories,protein_tenths_g,note FROM nutrition_entries " +
                "WHERE journey_id=? AND logged_at>=? AND logged_at<? ORDER BY logged_at DESC",
            arrayOf(cleanId, dayStartMs.toString(), dayEndMs.toString()),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "loggedAt" to cursor.getLong(2),
                            "mealSlot" to cursor.getString(3),
                            "calories" to if (cursor.isNull(4)) null else cursor.getInt(4),
                            "proteinTenthsG" to if (cursor.isNull(5)) null else cursor.getInt(5),
                            "note" to if (cursor.isNull(6)) null else cursor.getString(6),
                        ),
                    )
                }
            }
        }
        val sleep = db.rawQuery(
            "SELECT id,journey_id,sleep_date,duration_minutes,quality,note FROM sleep_entries " +
                "WHERE journey_id=? AND sleep_date>=? AND sleep_date<? ORDER BY sleep_date DESC",
            arrayOf(cleanId, dayStartMs.toString(), dayEndMs.toString()),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "sleepDate" to cursor.getLong(2),
                            "durationMinutes" to cursor.getInt(3),
                            "quality" to cursor.getInt(4),
                            "note" to if (cursor.isNull(5)) null else cursor.getString(5),
                        ),
                    )
                }
            }
        }
        val activities = db.rawQuery(
            "SELECT id,journey_id,logged_at,activity_type,duration_minutes,calories,note FROM activity_entries " +
                "WHERE journey_id=? AND logged_at>=? AND logged_at<? ORDER BY logged_at DESC",
            arrayOf(cleanId, dayStartMs.toString(), dayEndMs.toString()),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "loggedAt" to cursor.getLong(2),
                            "activityType" to cursor.getString(3),
                            "durationMinutes" to cursor.getInt(4),
                            "calories" to if (cursor.isNull(5)) null else cursor.getInt(5),
                            "note" to if (cursor.isNull(6)) null else cursor.getString(6),
                        ),
                    )
                }
            }
        }
        val habits = db.rawQuery(
            "SELECT h.id,h.journey_id,h.title,h.target_per_day,h.archived,h.created_at," +
                "COALESCE((SELECT l.completed_count FROM habit_logs l WHERE l.habit_id=h.id AND l.logged_date=? LIMIT 1), 0) " +
                "FROM habit_definitions h WHERE h.journey_id=? AND h.archived=0 ORDER BY h.created_at ASC",
            arrayOf(dayStartMs.toString(), cleanId),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "title" to cursor.getString(2),
                            "targetPerDay" to cursor.getInt(3),
                            "archived" to (cursor.getInt(4) == 1),
                            "createdAt" to cursor.getLong(5),
                            "completedToday" to cursor.getInt(6),
                        ),
                    )
                }
            }
        }
        return mapOf(
            "nutrition" to nutrition,
            "sleep" to sleep,
            "activities" to activities,
            "habits" to habits,
        )
    }

    fun listSleepRange(
        db: SQLiteDatabase,
        journeyId: String,
        rangeStartMs: Long,
        rangeEndMs: Long,
    ): List<Map<String, Any?>> {
        val cleanId = requireJourneyExists(db, journeyId)
        return db.rawQuery(
            "SELECT id,journey_id,sleep_date,duration_minutes,quality,note FROM sleep_entries " +
                "WHERE journey_id=? AND sleep_date>=? AND sleep_date<? ORDER BY sleep_date ASC",
            arrayOf(cleanId, rangeStartMs.toString(), rangeEndMs.toString()),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "sleepDate" to cursor.getLong(2),
                            "durationMinutes" to cursor.getInt(3),
                            "quality" to cursor.getInt(4),
                            "note" to if (cursor.isNull(5)) null else cursor.getString(5),
                        ),
                    )
                }
            }
        }
    }

    fun upsertNutrition(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        loggedAt: Long,
        mealSlot: String,
        calories: Int?,
        proteinTenthsG: Int?,
        note: String?,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanLoggedAt = requireTimestamp(loggedAt)
        if (mealSlot !in mealSlots) fail("invalidMedia")
        if (calories != null && calories !in 0..20_000) fail("invalidMedia")
        if (proteinTenthsG != null && proteinTenthsG !in 0..10_000) fail("invalidMedia")
        val cleanNote = cleanNote(note)
        val entryId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (id == null) {
                db.execSQL(
                    "INSERT INTO nutrition_entries(id,journey_id,logged_at,meal_slot,calories,protein_tenths_g,note) VALUES(?,?,?,?,?,?,?)",
                    arrayOf<Any?>(entryId, cleanJourney, cleanLoggedAt, mealSlot, calories, proteinTenthsG, cleanNote),
                )
            } else {
                db.execSQL(
                    "UPDATE nutrition_entries SET logged_at=?, meal_slot=?, calories=?, protein_tenths_g=?, note=? WHERE id=? AND journey_id=?",
                    arrayOf<Any?>(cleanLoggedAt, mealSlot, calories, proteinTenthsG, cleanNote, entryId, cleanJourney),
                )
            }
            syncTimelineEvent(db, cleanJourney, "nutrition", cleanLoggedAt, entryId, cleanNote ?: mealSlot, now)
        }
        return entryId
    }

    fun deleteNutrition(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM nutrition_entries WHERE id=?", arrayOf(cleanId))
            deleteTimelineEventByRef(db, "nutrition", cleanId)
        }
    }

    fun upsertSleep(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        sleepDate: Long,
        durationMinutes: Int,
        quality: Int,
        note: String?,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanDate = requireTimestamp(sleepDate)
        if (durationMinutes !in 1..1440 || quality !in 1..5) fail("invalidMedia")
        val cleanNote = cleanNote(note)
        val entryId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (id == null) {
                db.execSQL(
                    "INSERT INTO sleep_entries(id,journey_id,sleep_date,duration_minutes,quality,note) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(entryId, cleanJourney, cleanDate, durationMinutes, quality, cleanNote),
                )
            } else {
                db.execSQL(
                    "UPDATE sleep_entries SET sleep_date=?, duration_minutes=?, quality=?, note=? WHERE id=? AND journey_id=?",
                    arrayOf<Any?>(cleanDate, durationMinutes, quality, cleanNote, entryId, cleanJourney),
                )
            }
            val summary = "${durationMinutes / 60}h ${durationMinutes % 60}m"
            syncTimelineEvent(db, cleanJourney, "sleep", cleanDate, entryId, cleanNote ?: summary, now)
        }
        return entryId
    }

    fun deleteSleep(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM sleep_entries WHERE id=?", arrayOf(cleanId))
            deleteTimelineEventByRef(db, "sleep", cleanId)
        }
    }

    fun upsertActivity(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        loggedAt: Long,
        activityType: String,
        durationMinutes: Int,
        calories: Int?,
        note: String?,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanLoggedAt = requireTimestamp(loggedAt)
        if (activityType !in activityTypes || durationMinutes !in 1..1440) fail("invalidMedia")
        if (calories != null && calories !in 0..20_000) fail("invalidMedia")
        val cleanNote = cleanNote(note)
        val entryId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (id == null) {
                db.execSQL(
                    "INSERT INTO activity_entries(id,journey_id,logged_at,activity_type,duration_minutes,calories,note) VALUES(?,?,?,?,?,?,?)",
                    arrayOf<Any?>(entryId, cleanJourney, cleanLoggedAt, activityType, durationMinutes, calories, cleanNote),
                )
            } else {
                db.execSQL(
                    "UPDATE activity_entries SET logged_at=?, activity_type=?, duration_minutes=?, calories=?, note=? WHERE id=? AND journey_id=?",
                    arrayOf<Any?>(cleanLoggedAt, activityType, durationMinutes, calories, cleanNote, entryId, cleanJourney),
                )
            }
            syncTimelineEvent(db, cleanJourney, "activity", cleanLoggedAt, entryId, cleanNote ?: "$activityType · ${durationMinutes}m", now)
        }
        return entryId
    }

    fun deleteActivity(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM activity_entries WHERE id=?", arrayOf(cleanId))
            deleteTimelineEventByRef(db, "activity", cleanId)
        }
    }

    fun createHabit(
        db: SQLiteDatabase,
        journeyId: String,
        title: String,
        targetPerDay: Int,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanTitle = cleanText(title, 60)
        if (targetPerDay !in 1..100) fail("invalidMedia")
        val id = newOpaqueId()
        val now = System.currentTimeMillis()
        db.execSQL(
            "INSERT INTO habit_definitions(id,journey_id,title,target_per_day,archived,created_at) VALUES(?,?,?,?,0,?)",
            arrayOf<Any?>(id, cleanJourney, cleanTitle, targetPerDay, now),
        )
        return id
    }

    fun archiveHabit(db: SQLiteDatabase, habitId: String) {
        val cleanId = requireOpaque(habitId)
        db.execSQL("UPDATE habit_definitions SET archived=1 WHERE id=?", arrayOf(cleanId))
    }

    fun upsertHabitLog(
        db: SQLiteDatabase,
        habitId: String,
        loggedDate: Long,
        completedCount: Int,
    ) {
        val cleanId = requireOpaque(habitId)
        val cleanDate = requireTimestamp(loggedDate)
        if (completedCount !in 0..500) fail("invalidMedia")
        val meta = db.rawQuery(
            "SELECT journey_id, title FROM habit_definitions WHERE id=? LIMIT 1",
            arrayOf(cleanId),
        ).use { cursor ->
            if (!cursor.moveToFirst()) fail("missing")
            cursor.getString(0) to cursor.getString(1)
        }
        val now = System.currentTimeMillis()
        val timelineRef = "$cleanId:$cleanDate"
        MediaCatalog.transaction(db) {
            db.execSQL(
                "INSERT INTO habit_logs(id,habit_id,logged_date,completed_count,created_at) VALUES(?,?,?,?,?) " +
                    "ON CONFLICT(habit_id, logged_date) DO UPDATE SET completed_count=excluded.completed_count",
                arrayOf<Any?>(newOpaqueId(), cleanId, cleanDate, completedCount, now),
            )
            if (completedCount > 0) {
                syncTimelineEvent(db, meta.first, "habit", cleanDate, timelineRef, "${meta.second} ($completedCount)", now)
            } else {
                deleteTimelineEventByRef(db, "habit", timelineRef)
            }
        }
    }

    // -------------------------------------------------------------------------
    // Progress: Weight & Manual Body Measurements
    // -------------------------------------------------------------------------

    fun listWeightRecords(
        db: SQLiteDatabase,
        journeyId: String,
        fromMs: Long?,
        toMs: Long?,
    ): List<Map<String, Any?>> {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val bounds = StringBuilder("WHERE journey_id=?")
        val args = mutableListOf<String>(cleanJourney)
        if (fromMs != null) {
            bounds.append(" AND recorded_at>=?")
            args.add(fromMs.toString())
        }
        if (toMs != null) {
            bounds.append(" AND recorded_at<?")
            args.add(toMs.toString())
        }
        return db.rawQuery(
            "SELECT id,journey_id,recorded_at,weight_grams,note FROM weight_records $bounds ORDER BY recorded_at ASC, id ASC",
            args.toTypedArray(),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "recordedAt" to cursor.getLong(2),
                            "weightGrams" to cursor.getInt(3),
                            "note" to if (cursor.isNull(4)) null else cursor.getString(4),
                        ),
                    )
                }
            }
        }
    }

    fun upsertWeightRecord(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        recordedAt: Long,
        weightGrams: Int,
        note: String?,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanRecordedAt = requireTimestamp(recordedAt)
        // Product Master §23.4: 20 kg to 400 kg bounds, stored losslessly in grams.
        if (weightGrams !in 20_000..400_000) fail("invalidMedia")
        val cleanNote = cleanNote(note)
        val recordId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (id == null) {
                db.execSQL(
                    "INSERT INTO weight_records(id,journey_id,recorded_at,weight_grams,note) VALUES(?,?,?,?,?)",
                    arrayOf<Any?>(recordId, cleanJourney, cleanRecordedAt, weightGrams, cleanNote),
                )
            } else {
                db.execSQL(
                    "UPDATE weight_records SET recorded_at=?, weight_grams=?, note=? WHERE id=? AND journey_id=?",
                    arrayOf<Any?>(cleanRecordedAt, weightGrams, cleanNote, recordId, cleanJourney),
                )
            }
            val kgFormatted = String.format(java.util.Locale.US, "%.1f kg", weightGrams / 1000.0)
            syncTimelineEvent(db, cleanJourney, "weight", cleanRecordedAt, recordId, cleanNote ?: kgFormatted, now)
        }
        return recordId
    }

    fun deleteWeightRecord(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM weight_records WHERE id=?", arrayOf(cleanId))
            deleteTimelineEventByRef(db, "weight", cleanId)
        }
    }

    fun listMeasurementRecords(
        db: SQLiteDatabase,
        journeyId: String,
        metric: String?,
        fromMs: Long?,
        toMs: Long?,
    ): List<Map<String, Any?>> {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val bounds = StringBuilder("WHERE journey_id=?")
        val args = mutableListOf<String>(cleanJourney)
        if (metric != null) {
            bounds.append(" AND metric=?")
            args.add(requireMetric(metric))
        }
        if (fromMs != null) {
            bounds.append(" AND recorded_at>=?")
            args.add(fromMs.toString())
        }
        if (toMs != null) {
            bounds.append(" AND recorded_at<?")
            args.add(toMs.toString())
        }
        return db.rawQuery(
            "SELECT id,journey_id,recorded_at,metric,value_millimeters,note FROM measurement_records $bounds ORDER BY recorded_at ASC, id ASC",
            args.toTypedArray(),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "recordedAt" to cursor.getLong(2),
                            "metric" to cursor.getString(3),
                            "valueMillimeters" to cursor.getInt(4),
                            "note" to if (cursor.isNull(5)) null else cursor.getString(5),
                        ),
                    )
                }
            }
        }
    }

    fun upsertMeasurementRecord(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        recordedAt: Long,
        metric: String,
        valueMillimeters: Int,
        note: String?,
    ): String {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanRecordedAt = requireTimestamp(recordedAt)
        val cleanMetric = requireMetric(metric)
        if (cleanMetric == "height") {
            if (valueMillimeters !in 500..2800) fail("invalidMedia")
        } else if (valueMillimeters !in 10..3000) {
            fail("invalidMedia")
        }
        val cleanNote = cleanNote(note)
        val recordId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            if (id == null) {
                db.execSQL(
                    "INSERT INTO measurement_records(id,journey_id,recorded_at,metric,value_millimeters,note) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(recordId, cleanJourney, cleanRecordedAt, cleanMetric, valueMillimeters, cleanNote),
                )
            } else {
                db.execSQL(
                    "UPDATE measurement_records SET recorded_at=?, metric=?, value_millimeters=?, note=? WHERE id=? AND journey_id=?",
                    arrayOf<Any?>(cleanRecordedAt, cleanMetric, valueMillimeters, cleanNote, recordId, cleanJourney),
                )
            }
            val cmFormatted = String.format(java.util.Locale.US, "%s · %.1f cm", cleanMetric, valueMillimeters / 10.0)
            syncTimelineEvent(db, cleanJourney, "measurement", cleanRecordedAt, recordId, cleanNote ?: cmFormatted, now)
        }
        return recordId
    }

    fun deleteMeasurementRecord(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM measurement_records WHERE id=?", arrayOf(cleanId))
            deleteTimelineEventByRef(db, "measurement", cleanId)
        }
    }

    // -------------------------------------------------------------------------
    // Captures, Derivatives, & 30-Day Recently Deleted
    // -------------------------------------------------------------------------

    private const val retentionMs = 30L * 86_400_000L

    fun recordPhotoSaved(
        db: SQLiteDatabase,
        journeyId: String,
        originalId: String,
        thumbId: String,
        thumbWidth: Int,
        thumbHeight: Int,
        takenAt: Long,
        pose: String,
        alignedScale: Double?,
        alignedRadians: Double?,
        alignedDx: Double?,
        alignedDy: Double?,
    ) {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanOriginal = requireOpaque(originalId)
        val cleanThumb = requireOpaque(thumbId)
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            db.execSQL(
                "INSERT OR REPLACE INTO photo_derivatives(id,original_id,kind,width,height,created_at) VALUES(?,?,?,?,?,?)",
                arrayOf<Any?>(cleanThumb, cleanOriginal, "archive_thumb", maxOf(1, thumbWidth), maxOf(1, thumbHeight), now),
            )
            if (alignedScale != null && alignedRadians != null && alignedDx != null && alignedDy != null) {
                val alignedSummary = String.format(
                    java.util.Locale.US,
                    "s=%.4f,r=%.4f,x=%.4f,y=%.4f",
                    alignedScale,
                    alignedRadians,
                    alignedDx,
                    alignedDy,
                )
                db.execSQL(
                    "UPDATE capture_details SET exif_date=COALESCE(exif_date, ?) WHERE original=?",
                    arrayOf<Any?>(null, cleanOriginal),
                )
                // Record non-destructive alignment metadata separately from original media bytes.
                syncTimelineEvent(db, cleanJourney, "photo", takenAt, cleanOriginal, "$pose · $alignedSummary", now, mediaId = cleanOriginal)
            } else {
                syncTimelineEvent(db, cleanJourney, "photo", takenAt, cleanOriginal, pose, now, mediaId = cleanOriginal)
            }
        }
    }

    fun listProductionCaptures(
        db: SQLiteDatabase,
        journeyId: String?,
        pose: String?,
        offset: Int,
        limit: Int,
        maxOriginalBytes: Int,
    ): List<Map<String, Any?>> {
        if (offset !in 0..100_000 || limit !in 1..64) fail("invalidMedia")
        if (pose != null && pose !in setOf("front", "left", "right", "back")) fail("invalidMedia")
        val where = StringBuilder(
            "WHERE m.pending=0 AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id)"
        )
        val args = mutableListOf<String>()
        if (journeyId != null) {
            where.append(" AND c.journey=?")
            args.add(requireJourneyExists(db, journeyId))
        }
        if (pose != null) {
            where.append(" AND c.pose=?")
            args.add(pose)
        }
        args.add(limit.toString())
        args.add(offset.toString())
        return db.rawQuery(
            "SELECT m.id,m.size,m.digest,m.parent,m.pending,c.journey,c.taken_at,c.pose,c.orientation,c.exif_date," +
                "(SELECT child.id FROM media child WHERE child.parent=m.id AND child.pending=0 ORDER BY child.id LIMIT 1) " +
                "FROM capture_details c JOIN media m ON m.id=c.original " +
                "$where ORDER BY c.taken_at DESC, c.original DESC LIMIT ? OFFSET ?",
            args.toTypedArray(),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    val size = cursor.getLong(1)
                    if (size !in 1L..maxOriginalBytes.toLong()) fail("recovery")
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "byteCount" to size.toInt(),
                            "sha256" to cursor.getString(2),
                            "journey" to cursor.getString(5),
                            "takenAt" to cursor.getLong(6),
                            "pose" to cursor.getString(7),
                            "orientation" to cursor.getInt(8),
                            "exifDate" to if (cursor.isNull(9)) null else cursor.getString(9),
                            "thumbnail" to if (cursor.isNull(10)) null else cursor.getString(10),
                        ),
                    )
                }
            }
        }
    }

    fun moveToRecentlyDeleted(db: SQLiteDatabase, mediaId: String, removedAtMs: Long): Map<String, Any?> {
        val cleanId = requireOpaque(mediaId)
        val cleanRemoved = requireTimestamp(removedAtMs)
        val journeyId = db.rawQuery(
            "SELECT c.journey FROM capture_details c JOIN media m ON m.id=c.original WHERE c.original=? AND m.pending=0 LIMIT 1",
            arrayOf(cleanId),
        ).use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null } ?: fail("missing")

        val existing = db.rawQuery(
            "SELECT removed_at, purge_at FROM recently_deleted WHERE media_id=? LIMIT 1",
            arrayOf(cleanId),
        ).use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) to cursor.getLong(1) else null
        }
        val (effectiveRemoved, purgeAt) = if (existing != null) {
            existing
        } else {
            val calculatedPurge = cleanRemoved + retentionMs
            MediaCatalog.transaction(db) {
                db.execSQL(
                    "INSERT INTO recently_deleted(media_id,journey_id,removed_at,purge_at) VALUES(?,?,?,?)",
                    arrayOf<Any?>(cleanId, journeyId, cleanRemoved, calculatedPurge),
                )
            }
            cleanRemoved to calculatedPurge
        }
        return mapOf(
            "id" to cleanId,
            "journeyId" to journeyId,
            "removedAt" to effectiveRemoved,
            "purgeAt" to purgeAt,
        )
    }

    fun listRecentlyDeleted(db: SQLiteDatabase, journeyId: String?, nowMs: Long): List<Map<String, Any?>> {
        val cleanNow = requireTimestamp(nowMs)
        val scope = if (journeyId == null) "" else " AND c.journey=?"
        val args = if (journeyId == null) emptyArray() else arrayOf(requireJourneyExists(db, journeyId))
        return db.rawQuery(
            "SELECT m.id,m.size,m.digest,c.journey,c.taken_at,c.pose,c.orientation,c.exif_date," +
                "(SELECT child.id FROM media child WHERE child.parent=m.id AND child.pending=0 ORDER BY child.id LIMIT 1)," +
                "rd.removed_at,rd.purge_at " +
                "FROM recently_deleted rd " +
                "JOIN media m ON m.id=rd.media_id " +
                "JOIN capture_details c ON c.original=m.id " +
                "WHERE m.pending=0$scope ORDER BY rd.removed_at DESC",
            args,
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    val removedAt = cursor.getLong(9)
                    val purgeAt = cursor.getLong(10)
                    val restorable = cleanNow >= removedAt && cleanNow < purgeAt
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "byteCount" to cursor.getInt(1),
                            "sha256" to cursor.getString(2),
                            "journey" to cursor.getString(3),
                            "takenAt" to cursor.getLong(4),
                            "pose" to cursor.getString(5),
                            "orientation" to cursor.getInt(6),
                            "exifDate" to if (cursor.isNull(7)) null else cursor.getString(7),
                            "thumbnail" to if (cursor.isNull(8)) null else cursor.getString(8),
                            "removedAt" to removedAt,
                            "purgeAt" to purgeAt,
                            "restorable" to restorable,
                        ),
                    )
                }
            }
        }
    }

    fun restoreFromRecentlyDeleted(db: SQLiteDatabase, mediaId: String, nowMs: Long) {
        val cleanId = requireOpaque(mediaId)
        val cleanNow = requireTimestamp(nowMs)
        val row = db.rawQuery(
            "SELECT removed_at, purge_at FROM recently_deleted WHERE media_id=? LIMIT 1",
            arrayOf(cleanId),
        ).use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) to cursor.getLong(1) else null
        } ?: fail("missing")
        if (cleanNow < row.first || cleanNow >= row.second) fail("locked")
        MediaCatalog.transaction(db) {
            db.execSQL("DELETE FROM recently_deleted WHERE media_id=?", arrayOf(cleanId))
        }
    }

    fun collectAndDeleteMediaTree(db: SQLiteDatabase, mediaId: String): List<String> {
        val cleanId = requireOpaque(mediaId)
        val ids = mutableListOf<String>()
        MediaCatalog.transaction(db) {
            db.rawQuery("SELECT id FROM media WHERE parent=?", arrayOf(cleanId)).use { cursor ->
                while (cursor.moveToNext()) ids.add(cursor.getString(0))
            }
            ids.add(cleanId)
            db.execSQL("DELETE FROM timeline_events WHERE media_id=?", arrayOf(cleanId))
            db.execSQL("DELETE FROM recently_deleted WHERE media_id=?", arrayOf(cleanId))
            db.execSQL("DELETE FROM media WHERE parent=?", arrayOf(cleanId))
            db.execSQL("DELETE FROM media WHERE id=?", arrayOf(cleanId))
        }
        return ids
    }

    fun collectAndPurgeExpired(db: SQLiteDatabase, nowMs: Long): List<String> {
        val cleanNow = requireTimestamp(nowMs)
        val expiredIds = db.rawQuery(
            "SELECT media_id FROM recently_deleted WHERE purge_at<=? AND removed_at<=?",
            arrayOf(cleanNow.toString(), cleanNow.toString()),
        ).use { cursor ->
            buildList { while (cursor.moveToNext()) add(cursor.getString(0)) }
        }
        if (expiredIds.isEmpty()) return emptyList()
        val deletedFiles = mutableListOf<String>()
        for (id in expiredIds) {
            deletedFiles.addAll(collectAndDeleteMediaTree(db, id))
        }
        return deletedFiles
    }

    // -------------------------------------------------------------------------
    // Studio Projects, Profile Settings, Range Queries & Snapshots (Slice 3D)
    // -------------------------------------------------------------------------

    private val projectKinds = setOf("automovie", "lifemovie", "report", "share_card")
    private val projectStatuses = setOf("draft", "rendering", "ready", "interrupted")

    fun listStudioProjects(db: SQLiteDatabase, journeyId: String): List<Map<String, Any?>> {
        val cleanJourney = requireJourneyExists(db, journeyId)
        return db.rawQuery(
            "SELECT id,journey_id,kind,title,config_json,status,created_at,updated_at " +
                "FROM saved_studio_projects WHERE journey_id=? ORDER BY updated_at DESC",
            arrayOf(cleanJourney),
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "journeyId" to cursor.getString(1),
                            "kind" to cursor.getString(2),
                            "title" to cursor.getString(3),
                            "configJson" to cursor.getString(4),
                            "status" to cursor.getString(5),
                            "createdAt" to cursor.getLong(6),
                            "updatedAt" to cursor.getLong(7),
                        ),
                    )
                }
            }
        }
    }

    fun upsertStudioProject(
        db: SQLiteDatabase,
        id: String?,
        journeyId: String,
        kind: String,
        title: String,
        configJson: String,
        status: String,
    ): Map<String, Any?> {
        val cleanJourney = requireJourneyExists(db, journeyId)
        if (kind !in projectKinds || status !in projectStatuses) fail("invalidMedia")
        val cleanTitle = cleanText(title, 80)
        if (configJson.isBlank() || configJson.length > 32_768) fail("invalidMedia")
        val projectId = id?.let(::requireOpaque) ?: newOpaqueId()
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            val existingCreatedAt = db.rawQuery(
                "SELECT created_at FROM saved_studio_projects WHERE id=? LIMIT 1",
                arrayOf(projectId),
            ).use { if (it.moveToFirst()) it.getLong(0) else null }
            val createdAt = existingCreatedAt ?: now
            db.execSQL(
                "INSERT OR REPLACE INTO saved_studio_projects(id,journey_id,kind,title,config_json,status,created_at,updated_at) " +
                    "VALUES(?,?,?,?,?,?,?,?)",
                arrayOf<Any?>(projectId, cleanJourney, kind, cleanTitle, configJson, status, createdAt, now),
            )
        }
        return listStudioProjects(db, cleanJourney).first { it["id"] == projectId }
    }

    fun deleteStudioProject(db: SQLiteDatabase, id: String) {
        val cleanId = requireOpaque(id)
        db.execSQL("DELETE FROM saved_studio_projects WHERE id=?", arrayOf(cleanId))
    }

    fun readVaultProfileSettings(db: SQLiteDatabase): Map<String, Any?> {
        return db.rawQuery(
            "SELECT height_mm, show_bmi, age_years, updated_at FROM vault_profile_settings WHERE id=1 LIMIT 1",
            null,
        ).use { cursor ->
            if (cursor.moveToFirst()) {
                mapOf(
                    "heightMillimeters" to if (cursor.isNull(0)) null else cursor.getInt(0),
                    "showBmi" to (cursor.getInt(1) == 1),
                    "ageYears" to if (cursor.isNull(2)) null else cursor.getInt(2),
                    "updatedAt" to cursor.getLong(3),
                )
            } else {
                mapOf(
                    "heightMillimeters" to null,
                    "showBmi" to false,
                    "ageYears" to null,
                    "updatedAt" to 0L,
                )
            }
        }
    }

    fun upsertVaultProfileSettings(
        db: SQLiteDatabase,
        heightMillimeters: Int?,
        showBmi: Boolean,
        ageYears: Int? = null,
        updateAge: Boolean = false,
    ): Map<String, Any?> {
        if (heightMillimeters != null && heightMillimeters !in 1000..2500) fail("invalidMedia")
        if (updateAge && ageYears != null && ageYears !in 13..120) fail("invalidMedia")
        val existing = readVaultProfileSettings(db)
        val effectiveAge = if (updateAge) ageYears else existing["ageYears"] as Int?
        val now = System.currentTimeMillis()
        MediaCatalog.transaction(db) {
            db.execSQL(
                "INSERT OR REPLACE INTO vault_profile_settings(id,height_mm,age_years,show_bmi,updated_at) VALUES(1,?,?,?,?)",
                arrayOf<Any?>(heightMillimeters, effectiveAge, if (showBmi) 1 else 0, now),
            )
        }
        return readVaultProfileSettings(db)
    }

    fun queryStudioRangeSummary(
        db: SQLiteDatabase,
        journeyId: String,
        startMs: Long,
        endMs: Long,
        pose: String?,
        includeWeight: Boolean,
    ): Map<String, Any?> {
        val cleanJourney = requireJourneyExists(db, journeyId)
        val cleanStart = requireTimestamp(startMs)
        val cleanEnd = requireTimestamp(endMs)
        if (cleanEnd < cleanStart) fail("invalidMedia")
        if (pose != null && pose !in setOf("front", "left", "right", "back")) fail("invalidMedia")

        val journey = getJourney(db, cleanJourney) ?: fail("missing")
        val poseSql = if (pose == null) "" else " AND c.pose=?"
        val photoArgs = if (pose == null) {
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString())
        } else {
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString(), pose)
        }
        val photos = db.rawQuery(
            "SELECT m.id,m.size,m.digest,c.taken_at,c.pose,c.orientation," +
                "(SELECT child.id FROM media child WHERE child.parent=m.id AND child.pending=0 ORDER BY child.id LIMIT 1) " +
                "FROM capture_details c JOIN media m ON m.id=c.original " +
                "WHERE m.pending=0 AND c.journey=? AND c.taken_at BETWEEN ? AND ?$poseSql " +
                "AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id) " +
                "ORDER BY c.taken_at ASC, m.id ASC",
            photoArgs,
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "byteCount" to cursor.getInt(1),
                            "sha256" to cursor.getString(2),
                            "journey" to cleanJourney,
                            "takenAt" to cursor.getLong(3),
                            "pose" to cursor.getString(4),
                            "orientation" to cursor.getInt(5),
                            "thumbnail" to if (cursor.isNull(6)) null else cursor.getString(6),
                        ),
                    )
                }
            }
        }

        val activeDays = db.rawQuery(
            "SELECT COUNT(DISTINCT strftime('%Y-%m-%d', occurred_at / 1000, 'unixepoch')) " +
                "FROM timeline_events WHERE journey_id=? AND occurred_at BETWEEN ? AND ? " +
                "AND (media_id IS NULL OR NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=media_id))",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst()) it.getInt(0) else 0 }

        val weights = if (!includeWeight) {
            emptyList()
        } else {
            listWeightRecords(db, cleanJourney, cleanStart, cleanEnd)
        }
        val measurements = listMeasurementRecords(db, cleanJourney, null, cleanStart, cleanEnd)
        val nutritionCount = db.rawQuery(
            "SELECT COUNT(*) FROM nutrition_entries WHERE journey_id=? AND logged_at BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst()) it.getInt(0) else 0 }
        val recordedCaloriesTotal: Int? = db.rawQuery(
            "SELECT SUM(calories) FROM nutrition_entries WHERE journey_id=? AND logged_at BETWEEN ? AND ? AND calories IS NOT NULL",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst() && !it.isNull(0)) it.getInt(0) else null }
        val sleepCount = db.rawQuery(
            "SELECT COUNT(*) FROM sleep_entries WHERE journey_id=? AND sleep_date BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst()) it.getInt(0) else 0 }
        val recordedSleepMinutesAvg: Int? = db.rawQuery(
            "SELECT CAST(ROUND(AVG(duration_minutes)) AS INTEGER) FROM sleep_entries WHERE journey_id=? AND sleep_date BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst() && !it.isNull(0)) it.getInt(0) else null }
        val activityCount = db.rawQuery(
            "SELECT COUNT(*) FROM activity_entries WHERE journey_id=? AND logged_at BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst()) it.getInt(0) else 0 }
        val recordedActivityMinutesTotal: Int? = db.rawQuery(
            "SELECT SUM(duration_minutes) FROM activity_entries WHERE journey_id=? AND logged_at BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst() && !it.isNull(0)) it.getInt(0) else null }
        val habitCompletedCount = db.rawQuery(
            "SELECT COALESCE(SUM(hl.completed_count), 0) FROM habit_logs hl " +
                "JOIN habit_definitions hd ON hd.id=hl.habit_id " +
                "WHERE hd.journey_id=? AND hl.logged_date BETWEEN ? AND ?",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst()) it.getInt(0) else 0 }
        val waterHabitCount: Int? = db.rawQuery(
            "SELECT SUM(hl.completed_count) FROM habit_logs hl " +
                "JOIN habit_definitions hd ON hd.id=hl.habit_id " +
                "WHERE hd.journey_id=? AND hl.logged_date BETWEEN ? AND ? " +
                "AND (LOWER(hd.title) LIKE '%water%' OR LOWER(hd.title) LIKE '%hydrat%' OR LOWER(hd.title) LIKE '%agua%' OR LOWER(hd.title) LIKE '%água%' OR LOWER(hd.title) LIKE '%wasser%' OR LOWER(hd.title) LIKE '%eau%' OR LOWER(hd.title) LIKE '%air%' OR LOWER(hd.title) LIKE '%nước%' OR hd.title LIKE '%น้ำ%' OR hd.title LIKE '%पानी%' OR hd.title LIKE '%水%')",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst() && !it.isNull(0)) it.getInt(0) else null }
        val stepsHabitCount: Int? = db.rawQuery(
            "SELECT SUM(hl.completed_count) FROM habit_logs hl " +
                "JOIN habit_definitions hd ON hd.id=hl.habit_id " +
                "WHERE hd.journey_id=? AND hl.logged_date BETWEEN ? AND ? " +
                "AND (LOWER(hd.title) LIKE '%step%' OR LOWER(hd.title) LIKE '%walk%' OR LOWER(hd.title) LIKE '%paso%' OR LOWER(hd.title) LIKE '%passo%' OR LOWER(hd.title) LIKE '%schritt%' OR LOWER(hd.title) LIKE '%langkah%' OR LOWER(hd.title) LIKE '%bước%' OR hd.title LIKE '%ก้าว%' OR hd.title LIKE '%कदम%' OR hd.title LIKE '%步%')",
            arrayOf(cleanJourney, cleanStart.toString(), cleanEnd.toString()),
        ).use { if (it.moveToFirst() && !it.isNull(0)) it.getInt(0) else null }

        val profile = readVaultProfileSettings(db)
        return mapOf(
            "journey" to journey,
            "photos" to photos,
            "activeDays" to activeDays,
            "weights" to weights,
            "measurements" to measurements,
            "nutritionCount" to nutritionCount,
            "sleepCount" to sleepCount,
            "activityCount" to activityCount,
            "habitCompletedCount" to habitCompletedCount,
            "recordedCaloriesTotal" to recordedCaloriesTotal,
            "recordedSleepMinutesAvg" to recordedSleepMinutesAvg,
            "recordedActivityMinutesTotal" to recordedActivityMinutesTotal,
            "waterHabitCount" to waterHabitCount,
            "stepsHabitCount" to stepsHabitCount,
            "profileSettings" to profile,
        )
    }

    fun listActiveExportOriginals(db: SQLiteDatabase, journeyId: String?): List<Map<String, Any?>> {
        val scope = if (journeyId == null) "" else " AND c.journey=?"
        val args = if (journeyId == null) emptyArray() else arrayOf(requireJourneyExists(db, journeyId))
        return db.rawQuery(
            "SELECT m.id,m.size,m.digest,c.journey,c.taken_at,c.pose " +
                "FROM capture_details c JOIN media m ON m.id=c.original " +
                "WHERE m.pending=0$scope " +
                "AND NOT EXISTS (SELECT 1 FROM recently_deleted rd WHERE rd.media_id=m.id) " +
                "ORDER BY c.taken_at ASC, m.id ASC",
            args,
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "byteCount" to cursor.getInt(1),
                            "sha256" to cursor.getString(2),
                            "journey" to cursor.getString(3),
                            "takenAt" to cursor.getLong(4),
                            "pose" to cursor.getString(5),
                        ),
                    )
                }
            }
        }
    }

    fun exportCatalogSnapshotJson(db: SQLiteDatabase, excludeDeleted: Boolean = true): JSONObject {
        val trashedIds = if (excludeDeleted) {
            db.rawQuery("SELECT media_id FROM recently_deleted", null).use { c ->
                buildSet { while (c.moveToNext()) add(c.getString(0)) }
            }
        } else {
            emptySet()
        }

        fun rowsToJson(sql: String, args: Array<String> = emptyArray(), filter: ((Map<String, Any?>) -> Boolean)? = null): JSONArray {
            val arr = JSONArray()
            db.rawQuery(sql, args).use { cursor ->
                while (cursor.moveToNext()) {
                    val rowMap = mutableMapOf<String, Any?>()
                    val obj = JSONObject()
                    for (i in 0 until cursor.columnCount) {
                        val name = cursor.getColumnName(i)
                        val value: Any? = when (cursor.getType(i)) {
                            Cursor.FIELD_TYPE_NULL -> null
                            Cursor.FIELD_TYPE_INTEGER -> cursor.getLong(i)
                            Cursor.FIELD_TYPE_FLOAT -> cursor.getDouble(i)
                            Cursor.FIELD_TYPE_STRING -> cursor.getString(i)
                            else -> null
                        }
                        rowMap[name] = value
                        obj.put(name, value ?: JSONObject.NULL)
                    }
                    if (filter == null || filter(rowMap)) {
                        arr.put(obj)
                    }
                }
            }
            return arr
        }

        val root = JSONObject()
        root.put("schemaVersion", MediaCatalog.version)
        root.put("media", rowsToJson("SELECT id,size,digest,parent,pending FROM media WHERE pending=0") { row ->
            val id = row["id"] as? String
            val parent = row["parent"] as? String
            id !in trashedIds && parent !in trashedIds
        })
        root.put("capture_details", rowsToJson("SELECT original,journey,taken_at,pose,orientation,exif_date FROM capture_details") { row ->
            (row["original"] as? String) !in trashedIds
        })
        root.put("photo_derivatives", rowsToJson("SELECT id,original_id,kind,width,height,created_at FROM photo_derivatives") { row ->
            (row["original_id"] as? String) !in trashedIds && (row["id"] as? String) !in trashedIds
        })
        root.put("journeys", rowsToJson("SELECT id,title,goal_type,started_at,duration_days,created_at,updated_at,archived FROM journeys"))
        root.put("timeline_events", rowsToJson("SELECT id,journey_id,event_type,occurred_at,media_id,reference_id,summary,created_at FROM timeline_events") { row ->
            val mediaId = row["media_id"] as? String
            mediaId == null || mediaId !in trashedIds
        })
        root.put("weight_records", rowsToJson("SELECT id,journey_id,recorded_at,weight_grams,note FROM weight_records"))
        root.put("measurement_records", rowsToJson("SELECT id,journey_id,recorded_at,metric,value_millimeters,note FROM measurement_records"))
        root.put("nutrition_entries", rowsToJson("SELECT id,journey_id,logged_at,meal_slot,calories,protein_tenths_g,note FROM nutrition_entries"))
        root.put("sleep_entries", rowsToJson("SELECT id,journey_id,sleep_date,duration_minutes,quality,note FROM sleep_entries"))
        root.put("activity_entries", rowsToJson("SELECT id,journey_id,logged_at,activity_type,duration_minutes,calories,note FROM activity_entries"))
        root.put("habit_definitions", rowsToJson("SELECT id,journey_id,title,target_per_day,archived,created_at FROM habit_definitions"))
        root.put("habit_logs", rowsToJson("SELECT id,habit_id,logged_date,completed_count,created_at FROM habit_logs"))
        root.put("saved_studio_projects", rowsToJson("SELECT id,journey_id,kind,title,config_json,status,created_at,updated_at FROM saved_studio_projects"))
        root.put("vault_profile_settings", rowsToJson("SELECT id,height_mm,age_years,show_bmi,updated_at FROM vault_profile_settings"))
        return root
    }

    fun restoreCatalogSnapshotJson(db: SQLiteDatabase, root: JSONObject) {
        fun optNullableLong(obj: JSONObject, key: String): Long? =
            if (obj.isNull(key)) null else obj.getLong(key)

        fun optNullableInt(obj: JSONObject, key: String): Int? =
            if (obj.isNull(key)) null else obj.getInt(key)

        fun optNullableString(obj: JSONObject, key: String): String? =
            if (obj.isNull(key)) null else obj.getString(key)

        val version = root.optInt("schemaVersion", 0)
        if (version !in 1..MediaCatalog.version) fail("invalidMedia")

        MediaCatalog.transaction(db) {
            val journeys = root.optJSONArray("journeys") ?: JSONArray()
            for (i in 0 until journeys.length()) {
                val r = journeys.getJSONObject(i)
                val title = cleanText(r.getString("title"), 80)
                val goalType = r.getString("goal_type").also {
                    if (it !in goalTypes) fail("invalidMedia")
                }
                val startedAt = requireTimestamp(r.getLong("started_at"))
                val durationDays = optNullableInt(r, "duration_days")?.also {
                    if (it !in 1..3650) fail("invalidMedia")
                }
                val createdAt = requireTimestamp(r.getLong("created_at"))
                val updatedAt = requireTimestamp(r.getLong("updated_at"))
                val archived = r.getInt("archived").also {
                    if (it !in 0..1) fail("invalidMedia")
                }
                db.execSQL(
                    "INSERT INTO journeys(id,title,goal_type,started_at,duration_days,created_at,updated_at,archived) VALUES(?,?,?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        title,
                        goalType,
                        startedAt,
                        durationDays,
                        createdAt,
                        updatedAt,
                        archived,
                    ),
                )
            }

            val media = root.optJSONArray("media") ?: JSONArray()
            for (i in 0 until media.length()) {
                val r = media.getJSONObject(i)
                val size = r.getInt("size").also { if (it <= 0) fail("invalidMedia") }
                val digest = r.getString("digest").also {
                    if (!sha256Hex.matches(it)) fail("invalidMedia")
                }
                db.execSQL(
                    "INSERT INTO media(id,size,digest,parent,pending) VALUES(?,?,?,?,0)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        size,
                        digest,
                        optNullableString(r, "parent")?.let(::requireOpaque),
                    ),
                )
            }

            val captures = root.optJSONArray("capture_details") ?: JSONArray()
            for (i in 0 until captures.length()) {
                val r = captures.getJSONObject(i)
                val takenAt = requireTimestamp(r.getLong("taken_at"))
                val pose = r.getString("pose").also {
                    if (it !in setOf("front", "left", "right", "back")) fail("invalidMedia")
                }
                val orientation = r.getInt("orientation").also {
                    if (it !in 1..8) fail("invalidMedia")
                }
                val exifDate = optNullableString(r, "exif_date")?.also {
                    if (!CaptureDetails.exifDate.matches(it)) fail("invalidMedia")
                }
                db.execSQL(
                    "INSERT INTO capture_details(original,journey,taken_at,pose,orientation,exif_date) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("original")),
                        requireOpaque(r.getString("journey")),
                        takenAt,
                        pose,
                        orientation,
                        exifDate,
                    ),
                )
            }

            val derivatives = root.optJSONArray("photo_derivatives") ?: JSONArray()
            for (i in 0 until derivatives.length()) {
                val r = derivatives.getJSONObject(i)
                val kind = r.getString("kind").also {
                    if (it !in derivativeKinds) fail("invalidMedia")
                }
                val width = r.getInt("width").also { if (it !in 1..16_384) fail("invalidMedia") }
                val height = r.getInt("height").also { if (it !in 1..16_384) fail("invalidMedia") }
                val createdAt = requireTimestamp(r.getLong("created_at"))
                db.execSQL(
                    "INSERT INTO photo_derivatives(id,original_id,kind,width,height,created_at) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("original_id")),
                        kind,
                        width,
                        height,
                        createdAt,
                    ),
                )
            }

            val events = root.optJSONArray("timeline_events") ?: JSONArray()
            for (i in 0 until events.length()) {
                val r = events.getJSONObject(i)
                val eventType = r.getString("event_type").also {
                    if (it !in timelineEventTypes) fail("invalidMedia")
                }
                val occurredAt = requireTimestamp(r.getLong("occurred_at"))
                val referenceId = optNullableString(r, "reference_id")?.let { cleanText(it, 128) }
                val summary = cleanNote(optNullableString(r, "summary"))
                val createdAt = requireTimestamp(r.getLong("created_at"))
                db.execSQL(
                    "INSERT INTO timeline_events(id,journey_id,event_type,occurred_at,media_id,reference_id,summary,created_at) VALUES(?,?,?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        eventType,
                        occurredAt,
                        optNullableString(r, "media_id")?.let(::requireOpaque),
                        referenceId,
                        summary,
                        createdAt,
                    ),
                )
            }

            val weights = root.optJSONArray("weight_records") ?: JSONArray()
            for (i in 0 until weights.length()) {
                val r = weights.getJSONObject(i)
                val recordedAt = requireTimestamp(r.getLong("recorded_at"))
                val weightGrams = r.getInt("weight_grams").also {
                    if (it !in 20_000..400_000) fail("invalidMedia")
                }
                val note = cleanNote(optNullableString(r, "note"))
                db.execSQL(
                    "INSERT INTO weight_records(id,journey_id,recorded_at,weight_grams,note) VALUES(?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        recordedAt,
                        weightGrams,
                        note,
                    ),
                )
            }

            val measurements = root.optJSONArray("measurement_records") ?: JSONArray()
            for (i in 0 until measurements.length()) {
                val r = measurements.getJSONObject(i)
                val recordedAt = requireTimestamp(r.getLong("recorded_at"))
                val metric = requireMetric(r.getString("metric"))
                val valueMm = r.getInt("value_millimeters").also { value ->
                    val range = if (metric == "height") 500..2800 else 10..3000
                    if (value !in range) fail("invalidMedia")
                }
                val note = cleanNote(optNullableString(r, "note"))
                db.execSQL(
                    "INSERT INTO measurement_records(id,journey_id,recorded_at,metric,value_millimeters,note) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        recordedAt,
                        metric,
                        valueMm,
                        note,
                    ),
                )
            }

            val nutrition = root.optJSONArray("nutrition_entries") ?: JSONArray()
            for (i in 0 until nutrition.length()) {
                val r = nutrition.getJSONObject(i)
                val loggedAt = requireTimestamp(r.getLong("logged_at"))
                val mealSlot = r.getString("meal_slot").also {
                    if (it !in mealSlots) fail("invalidMedia")
                }
                val calories = optNullableInt(r, "calories")?.also {
                    if (it !in 0..20_000) fail("invalidMedia")
                }
                val protein = optNullableInt(r, "protein_tenths_g")?.also {
                    if (it !in 0..10_000) fail("invalidMedia")
                }
                val note = cleanNote(optNullableString(r, "note"))
                db.execSQL(
                    "INSERT INTO nutrition_entries(id,journey_id,logged_at,meal_slot,calories,protein_tenths_g,note) VALUES(?,?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        loggedAt,
                        mealSlot,
                        calories,
                        protein,
                        note,
                    ),
                )
            }

            val sleep = root.optJSONArray("sleep_entries") ?: JSONArray()
            for (i in 0 until sleep.length()) {
                val r = sleep.getJSONObject(i)
                val sleepDate = requireTimestamp(r.getLong("sleep_date"))
                val durationMinutes = r.getInt("duration_minutes").also {
                    if (it !in 1..1440) fail("invalidMedia")
                }
                val quality = r.getInt("quality").also {
                    if (it !in 1..5) fail("invalidMedia")
                }
                val note = cleanNote(optNullableString(r, "note"))
                db.execSQL(
                    "INSERT INTO sleep_entries(id,journey_id,sleep_date,duration_minutes,quality,note) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        sleepDate,
                        durationMinutes,
                        quality,
                        note,
                    ),
                )
            }

            val activity = root.optJSONArray("activity_entries") ?: JSONArray()
            for (i in 0 until activity.length()) {
                val r = activity.getJSONObject(i)
                val loggedAt = requireTimestamp(r.getLong("logged_at"))
                val activityType = r.getString("activity_type").also {
                    if (it !in activityTypes) fail("invalidMedia")
                }
                val durationMinutes = r.getInt("duration_minutes").also {
                    if (it !in 1..1440) fail("invalidMedia")
                }
                val calories = optNullableInt(r, "calories")?.also {
                    if (it !in 0..20_000) fail("invalidMedia")
                }
                val note = cleanNote(optNullableString(r, "note"))
                db.execSQL(
                    "INSERT INTO activity_entries(id,journey_id,logged_at,activity_type,duration_minutes,calories,note) VALUES(?,?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        loggedAt,
                        activityType,
                        durationMinutes,
                        calories,
                        note,
                    ),
                )
            }

            val habitDefs = root.optJSONArray("habit_definitions") ?: JSONArray()
            for (i in 0 until habitDefs.length()) {
                val r = habitDefs.getJSONObject(i)
                val title = cleanText(r.getString("title"), 60)
                val targetPerDay = r.getInt("target_per_day").also {
                    if (it !in 1..100) fail("invalidMedia")
                }
                val archived = r.getInt("archived").also {
                    if (it !in 0..1) fail("invalidMedia")
                }
                val createdAt = requireTimestamp(r.getLong("created_at"))
                db.execSQL(
                    "INSERT INTO habit_definitions(id,journey_id,title,target_per_day,archived,created_at) VALUES(?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        title,
                        targetPerDay,
                        archived,
                        createdAt,
                    ),
                )
            }

            val habitLogs = root.optJSONArray("habit_logs") ?: JSONArray()
            for (i in 0 until habitLogs.length()) {
                val r = habitLogs.getJSONObject(i)
                val loggedDate = requireTimestamp(r.getLong("logged_date"))
                val completedCount = r.getInt("completed_count").also {
                    if (it !in 0..500) fail("invalidMedia")
                }
                val createdAt = requireTimestamp(r.getLong("created_at"))
                db.execSQL(
                    "INSERT INTO habit_logs(id,habit_id,logged_date,completed_count,created_at) VALUES(?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("habit_id")),
                        loggedDate,
                        completedCount,
                        createdAt,
                    ),
                )
            }

            val projects = root.optJSONArray("saved_studio_projects") ?: JSONArray()
            for (i in 0 until projects.length()) {
                val r = projects.getJSONObject(i)
                val kind = r.getString("kind").also {
                    if (it !in projectKinds) fail("invalidMedia")
                }
                val title = cleanText(r.getString("title"), 80)
                val configJson = r.getString("config_json").also {
                    if (it.isBlank() || it.length > 32_768) fail("invalidMedia")
                }
                val status = r.getString("status").also {
                    if (it !in projectStatuses) fail("invalidMedia")
                }
                val createdAt = requireTimestamp(r.getLong("created_at"))
                val updatedAt = requireTimestamp(r.getLong("updated_at"))
                db.execSQL(
                    "INSERT INTO saved_studio_projects(id,journey_id,kind,title,config_json,status,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?)",
                    arrayOf<Any?>(
                        requireOpaque(r.getString("id")),
                        requireOpaque(r.getString("journey_id")),
                        kind,
                        title,
                        configJson,
                        status,
                        createdAt,
                        updatedAt,
                    ),
                )
            }

            val profile = root.optJSONArray("vault_profile_settings") ?: JSONArray()
            if (profile.length() > 0) {
                val r = profile.getJSONObject(0)
                val heightMm = optNullableInt(r, "height_mm")?.also {
                    if (it !in 1000..2500) fail("invalidMedia")
                }
                val ageYears = optNullableInt(r, "age_years")?.also {
                    if (it !in 13..120) fail("invalidMedia")
                }
                val showBmi = r.getInt("show_bmi").also {
                    if (it !in 0..1) fail("invalidMedia")
                }
                val updatedAt = optNullableLong(r, "updated_at")?.let(::requireTimestamp)
                    ?: System.currentTimeMillis()
                db.execSQL(
                    "INSERT OR REPLACE INTO vault_profile_settings(id,height_mm,age_years,show_bmi,updated_at) VALUES(1,?,?,?,?)",
                    arrayOf<Any?>(
                        heightMm,
                        ageYears,
                        showBmi,
                        updatedAt,
                    ),
                )
            }
        }
    }
}
