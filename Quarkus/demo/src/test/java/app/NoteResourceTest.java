package app;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.Map;

import org.junit.jupiter.api.Test;

import io.quarkus.test.common.http.TestHTTPResource;
import io.quarkus.test.junit.QuarkusTest;
import io.quarkus.test.junit.QuarkusTestProfile;
import io.quarkus.test.junit.TestProfile;

@QuarkusTest
@TestProfile(NoteResourceTest.OwnDatabase.class)
class NoteResourceTest {

    /** A database in memory and a free port, not those of config/application.properties */
    public static class OwnDatabase implements QuarkusTestProfile {

        @Override
        public Map<String, String> getConfigOverrides() {
            return Map.of(
                    "quarkus.datasource.db-kind", "h2",
                    "quarkus.datasource.jdbc.url", "jdbc:h2:mem:notes",
                    "quarkus.http.test-port", "0");
        }

    }

    private final HttpClient client = HttpClient.newHttpClient();

    @TestHTTPResource("/")
    URI page;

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
        assertTrue(!content().contains("Foreign"));
    }

    private String content() throws Exception {
        return this.client.send(HttpRequest.newBuilder(this.page).build(), HttpResponse.BodyHandlers.ofString()).body();
    }

    private HttpResponse<String> post(String text, String origin) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(this.page.resolve("/notes"))
                .header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString("text=" + URLEncoder.encode(text, StandardCharsets.UTF_8)));
        if (origin != null) {
            request.header("Origin", origin);
        }
        return this.client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

}
