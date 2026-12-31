package app

import io.ktor.client.request.forms.submitForm
import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.statement.HttpResponse
import io.ktor.client.statement.bodyAsText
import io.ktor.http.HttpStatusCode
import io.ktor.http.parameters
import io.ktor.server.testing.ApplicationTestBuilder
import io.ktor.server.testing.testApplication
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse

class ApplicationTest {

    @Test
    fun addsANote() = test("add") {
        assertEquals(HttpStatusCode.SeeOther, post("First <note>").status)
        assertContains(client.get("/").bodyAsText(), "First &lt;note&gt;")
    }

    @Test
    fun refusesAnEmptyNote() = test("empty") {
        assertEquals(HttpStatusCode.UnprocessableEntity, post(" ").status)
    }

    @Test
    fun refusesOtherSites() = test("origin") {
        assertEquals(HttpStatusCode.Forbidden, post("Foreign", "http://evil.example").status)
        assertFalse(client.get("/").bodyAsText().contains("Foreign"))
    }

    /** Every test has a database of its own in memory */
    private fun test(name: String, block: suspend ApplicationTestBuilder.() -> Unit) = testApplication {
        application { notes("jdbc:h2:mem:$name;DB_CLOSE_DELAY=-1") }
        block()
    }

    private suspend fun ApplicationTestBuilder.post(text: String, origin: String? = null): HttpResponse =
        createClient { followRedirects = false }.submitForm("/notes", parameters { append("text", text) }) {
            origin?.let { header("Origin", it) }
        }
}
