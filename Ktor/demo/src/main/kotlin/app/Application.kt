package app

import io.ktor.http.HttpStatusCode
import io.ktor.server.application.Application
import io.ktor.server.application.ApplicationStopped
import io.ktor.server.html.respondHtml
import io.ktor.server.request.receiveParameters
import io.ktor.server.response.respond
import io.ktor.server.routing.RoutingContext
import io.ktor.server.routing.get
import io.ktor.server.routing.post
import io.ktor.server.routing.routing
import java.net.URI
import java.net.URISyntaxException

fun Application.module() = notes(System.getenv("DATABASE_URL"))

fun Application.notes(databaseUrl: String?) {
    val notes = NoteRepository(databaseUrl)
    monitor.subscribe(ApplicationStopped) { notes.close() }

    routing {
        get("/") {
            respondNotes(notes)
        }
        post("/notes") {
            if (!isSameOrigin(call.request.headers["Origin"], call.request.headers["Host"])) {
                call.respond(HttpStatusCode.Forbidden)
                return@post
            }
            val text = call.receiveParameters()["text"].orEmpty().trim()
            if (text.isEmpty() || text.length > 200) {
                respondNotes(notes, HttpStatusCode.UnprocessableEntity, "A note has 1 to 200 characters")
                return@post
            }
            notes.add(text)
            call.response.headers.append("Location", "/")
            call.respond(HttpStatusCode.SeeOther)
        }
    }
}

private suspend fun RoutingContext.respondNotes(
    notes: NoteRepository,
    status: HttpStatusCode = HttpStatusCode.OK,
    error: String? = null,
) {
    val latest = notes.latest()
    call.respondHtml(status) { notesPage(notes.database, latest, error) }
}

/** Whether a form was sent by a page of this application, browsers name the origin of every form */
private fun isSameOrigin(origin: String?, host: String?): Boolean {
    if (origin == null) {
        return true
    }
    return try {
        URI(origin).authority.equals(host, ignoreCase = true)
    } catch (_: URISyntaxException) {
        false
    }
}
