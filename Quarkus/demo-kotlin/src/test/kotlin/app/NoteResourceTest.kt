package app

import java.net.URI
import java.net.URLEncoder
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse

import io.quarkus.test.common.http.TestHTTPResource
import io.quarkus.test.junit.QuarkusTest
import io.quarkus.test.junit.QuarkusTestProfile
import io.quarkus.test.junit.TestProfile
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** A database in memory and a free port, not those of config/application.properties */
class OwnDatabase : QuarkusTestProfile {

    override fun getConfigOverrides(): Map<String, String> = mapOf(
        "quarkus.datasource.db-kind" to "h2",
        "quarkus.datasource.jdbc.url" to "jdbc:h2:mem:notes",
        "quarkus.http.test-port" to "0"
    )

}

@QuarkusTest
@TestProfile(OwnDatabase::class)
class NoteResourceTest {

    private val client = HttpClient.newHttpClient()

    @TestHTTPResource("/")
    lateinit var page: URI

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
        client.send(HttpRequest.newBuilder(page).build(), HttpResponse.BodyHandlers.ofString()).body()

    private fun post(text: String, origin: String? = null): HttpResponse<String> {
        val request = HttpRequest.newBuilder(page.resolve("/notes"))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .POST(HttpRequest.BodyPublishers.ofString("text=" + URLEncoder.encode(text, Charsets.UTF_8)))
        if (origin != null) {
            request.header("Origin", origin)
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString())
    }

}
