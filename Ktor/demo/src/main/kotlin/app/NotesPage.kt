package app

import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.Properties
import kotlinx.html.FormMethod
import kotlinx.html.HTML
import kotlinx.html.InputType
import kotlinx.html.body
import kotlinx.html.button
import kotlinx.html.dd
import kotlinx.html.dl
import kotlinx.html.dt
import kotlinx.html.form
import kotlinx.html.h1
import kotlinx.html.h2
import kotlinx.html.head
import kotlinx.html.id
import kotlinx.html.input
import kotlinx.html.label
import kotlinx.html.lang
import kotlinx.html.li
import kotlinx.html.meta
import kotlinx.html.p
import kotlinx.html.style
import kotlinx.html.time
import kotlinx.html.title
import kotlinx.html.ul
import kotlinx.html.unsafe

private val format = DateTimeFormatter.ofPattern("d MMM yyyy, HH:mm", Locale.ENGLISH).withZone(ZoneOffset.UTC)

private val ktorVersion: String = Properties()
    .apply { Note::class.java.getResourceAsStream("/version.properties").use { load(it) } }
    .getProperty("ktor")

private const val STYLE = """
    :root { color-scheme: light dark; }
    body { font: 1rem/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
    dt { font-weight: 600; }
    dd { margin: 0; }
    form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
    input[type=text] { flex: 1; min-width: 12rem; }
    input, button { font: inherit; padding: .4rem .6rem; }
    time { opacity: .7; font-size: .875rem; }
"""

fun HTML.notesPage(database: String, notes: List<Note>, error: String?) {
    lang = "en"
    head {
        meta(charset = "utf-8")
        meta(name = "viewport", content = "width=device-width, initial-scale=1")
        title("Ktor demo")
        style { unsafe { +STYLE } }
    }
    body {
        h1 { +"Ktor demo" }
        dl {
            dt { +"Ktor" }
            dd { +ktorVersion }
            dt { +"Kotlin" }
            dd { +KotlinVersion.CURRENT.toString() }
            dt { +"Database" }
            dd { +database }
        }
        h2 { +"Notes" }
        form(action = "/notes", method = FormMethod.post) {
            label {
                htmlFor = "text"
                +"Note"
            }
            input(type = InputType.text, name = "text") {
                id = "text"
                maxLength = "200"
                required = true
            }
            button { +"Add" }
            error?.let { p { +it } }
        }
        ul {
            notes.forEach { note ->
                li {
                    +"${note.text} "
                    time {
                        dateTime = note.created.toString()
                        +format.format(note.created)
                    }
                }
            }
            if (notes.isEmpty()) {
                li { +"No notes yet." }
            }
        }
    }
}
