package app;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;

import io.micronaut.runtime.server.EmbeddedServer;
import io.micronaut.test.extensions.junit5.annotation.MicronautTest;
import jakarta.inject.Inject;
import org.junit.jupiter.api.Test;

@MicronautTest(transactional = false)
class NoteControllerTest {

    private final HttpClient client = HttpClient.newHttpClient();

    @Inject
    EmbeddedServer server;

    @Test
    void addsANote() throws Exception {
        assertEquals(303, post("First <note>", null).statusCode());
        assertTrue(content().contains("First &lt;note&gt;"));
    }

    @Test
    void refusesAnEmptyNote() throws Exception {
        assertEquals(422, post(" ", null).statusCode());
    }

    @Test
    void refusesOtherSites() throws Exception {
        assertEquals(403, post("Foreign", "http://evil.example").statusCode());
        assertFalse(content().contains("Foreign"));
    }

    private String content() throws Exception {
        return this.client.send(HttpRequest.newBuilder(this.server.getURI().resolve("/")).build(),
            HttpResponse.BodyHandlers.ofString()).body();
    }

    private HttpResponse<String> post(String text, String origin) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(this.server.getURI().resolve("/notes"))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .POST(HttpRequest.BodyPublishers.ofString("text=" + URLEncoder.encode(text, StandardCharsets.UTF_8)));
        if (origin != null) {
            request.header("Origin", origin);
        }
        return this.client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

}
