package com.example.app

import java.io.File
import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class NoteStoreTest {
    @get:Rule
    val folder = TemporaryFolder()

    @Test
    fun keepsTheNewestNotes() {
        val file = File(folder.root, "notes")
        for (number in 1..21) {
            NoteStore(file).add(" Grüße $number ", Instant.ofEpochMilli(number.toLong()))
        }

        val notes = NoteStore(file).load()
        assertEquals(20, notes.size)
        assertEquals(Note("Grüße 21", Instant.ofEpochMilli(21)), notes.first())
        assertEquals("Grüße 2", notes.last().text)
    }

    @Test
    fun refusesEmptyNotes() {
        assertEquals(emptyList<Note>(), NoteStore(File(folder.root, "notes")).add("   "))
    }
}
