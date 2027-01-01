package app

import org.http4k.core.HttpHandler
import org.http4k.core.Method.GET
import org.http4k.core.Method.POST
import org.http4k.core.Response
import org.http4k.core.Status
import org.http4k.core.Status.Companion.FORBIDDEN
import org.http4k.core.Status.Companion.OK
import org.http4k.core.Status.Companion.SEE_OTHER
import org.http4k.core.Status.Companion.UNPROCESSABLE_ENTITY
import org.http4k.core.body.form
import org.http4k.routing.bind
import org.http4k.routing.routes
import org.http4k.server.Jetty
import org.http4k.server.asServer

/** The application is a function from a request to a response */
fun app(notes: NoteRepository): HttpHandler {
    fun page(status: Status, error: String? = null) = Response(status)
        .header("Content-Type", "text/html; charset=utf-8")
        .body(NotesPage.render(notes.database(), notes.latest(), error))

    return routes(
        "/" bind GET to { page(OK) },
        "/notes" bind POST to { request ->
            when {
                !SameOrigin.check(request.header("Origin"), request.header("Host")) -> Response(FORBIDDEN)
                notes.add(request.form("text")) -> Response(SEE_OTHER).header("Location", "/")
                else -> page(UNPROCESSABLE_ENTITY, NotesPage.ERROR)
            }
        },
    )
}

object App {

    @JvmStatic
    fun main(args: Array<String>) {
        start(System.getenv("PORT")?.toInt() ?: 8080, NoteRepository(System.getenv("DATABASE_URL")))
    }

    @JvmStatic
    fun start(port: Int, notes: NoteRepository): RunningApp {
        val server = app(notes).asServer(Jetty(port)).start()
        return RunningApp(server.port()) { server.stop() }
    }
}
