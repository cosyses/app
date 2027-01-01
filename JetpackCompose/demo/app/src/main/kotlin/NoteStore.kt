package com.example.app

import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.time.Instant

data class Note(val text: String, val created: Instant)

/** Keeps the newest notes in a file of the application */
class NoteStore(private val file: File) {
    fun load(): List<Note> {
        if (!file.exists()) {
            return emptyList()
        }
        return DataInputStream(file.inputStream().buffered()).use { input ->
            List(input.readInt()) { Note(input.readUTF(), Instant.ofEpochMilli(input.readLong())) }
        }
    }

    /** Returns the notes with the new one, or the same notes if the text is empty */
    fun add(text: String, created: Instant = Instant.now()): List<Note> {
        val notes = load()
        if (text.isBlank()) {
            return notes
        }
        val changed = (listOf(Note(text.trim().take(200), created)) + notes).take(20)
        // Written to a second file first, so that a crash never leaves half a file
        val newFile = File("${file.path}.new")
        DataOutputStream(newFile.outputStream().buffered()).use { output ->
            output.writeInt(changed.size)
            for (note in changed) {
                output.writeUTF(note.text)
                output.writeLong(note.created.toEpochMilli())
            }
        }
        check(newFile.renameTo(file)) { "Could not write: $file" }
        return changed
    }
}
