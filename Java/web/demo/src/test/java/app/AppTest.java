package app;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/** Starts the application on a free port, with a database of its own in memory for every test */
class AppTest {

    private final HttpClient client = HttpClient.newHttpClient();
    private NoteRepository notes;
    private RunningApp app;

    @BeforeEach
    void start() throws Exception {
        notes = new NoteRepository("jdbc:h2:mem:" + UUID.randomUUID());
        app = App.start(0, notes);
    }

    @AfterEach
    void stop() {
        app.stop().run();
        notes.close();
    }

    @Test
    void addsANote() throws Exception {
        HttpResponse<String> response = post("Grüße <note>", null);
        assertEquals(303, response.statusCode());
        assertEquals("/", response.headers().firstValue("Location").orElseThrow());
        assertTrue(page().contains("Grüße &lt;note&gt;"));
    }

    @Test
    void refusesAnEmptyNote() throws Exception {
        HttpResponse<String> response = post(" ", null);
        assertEquals(422, response.statusCode());
        assertTrue(response.body().contains(NotesPage.ERROR));
    }

    @Test
    void refusesOtherSites() throws Exception {
        assertEquals(403, post("Foreign", "http://evil.example").statusCode());
        assertFalse(page().contains("Foreign"));
    }

    private String page() throws IOException, InterruptedException {
        HttpRequest request = HttpRequest.newBuilder(uri("/")).build();
        HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
        assertEquals(200, response.statusCode());
        return response.body();
    }

    private HttpResponse<String> post(String text, String origin) throws IOException, InterruptedException {
        HttpRequest.Builder request = HttpRequest.newBuilder(uri("/notes"))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .POST(HttpRequest.BodyPublishers.ofString("text=" + URLEncoder.encode(text, StandardCharsets.UTF_8)));
        if (origin != null) {
            request.header("Origin", origin);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    private URI uri(String path) {
        return URI.create("http://localhost:" + app.port() + path);
    }
}
