package app

import org.http4k.core.Method.GET
import org.http4k.core.Response
import org.http4k.core.Status.Companion.OK
import org.http4k.routing.bind
import org.http4k.routing.routes
import org.http4k.server.Jetty
import org.http4k.server.asServer

object App {

    @JvmStatic
    fun main(args: Array<String>) {
        val port = System.getenv("PORT")?.toInt() ?: 8080
        routes(
            "/" bind GET to { Response(OK).body("Kotlin ${KotlinVersion.CURRENT}") },
        ).asServer(Jetty(port)).start()
    }
}
