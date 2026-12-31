package app

import java.net.URLEncoder
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse

import io.micronaut.runtime.server.EmbeddedServer
import io.micronaut.test.extensions.junit5.annotation.MicronautTest
import jakarta.inject.Inject
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

@MicronautTest(transactional = false)
class NoteControllerTest {

    private val client = HttpClient.newHttpClient()

    @Inject
    lateinit var server: EmbeddedServer

    @Test
    fun addsANote() {
        assertEquals(303, post("First <note>").statusCode())
        assertTrue(content().contains("First &lt;note&gt;"))
    }

    @Test
    fun refusesAnEmptyNote() {
        assertEquals(422, post(" ").statusCode())
    }

    @Test
    fun refusesOtherSites() {
        assertEquals(403, post("Foreign", "http://evil.example").statusCode())
        assertFalse(content().contains("Foreign"))
    }

    private fun content(): String =
        client.send(HttpRequest.newBuilder(server.uri.resolve("/")).build(), HttpResponse.BodyHandlers.ofString()).body()

    private fun post(text: String, origin: String? = null): HttpResponse<String> {
        val request = HttpRequest.newBuilder(server.uri.resolve("/notes"))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .POST(HttpRequest.BodyPublishers.ofString("text=" + URLEncoder.encode(text, Charsets.UTF_8)))
        if (origin != null) {
            request.header("Origin", origin)
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString())
    }

}
