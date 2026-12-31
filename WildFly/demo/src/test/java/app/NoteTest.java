package app;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/** Without a server. Tests in a running server use Arquillian (wildfly-arquillian-container-managed) */
class NoteTest {

    @Test
    void acceptsFormsOfTheApplication() {
        assertTrue(SameOriginFilter.isSameHost("http://app.test:8080", "app.test:8080"));
        assertTrue(SameOriginFilter.isSameHost(null, "app.test"));
    }

    @Test
    void refusesFormsOfOtherSites() {
        assertFalse(SameOriginFilter.isSameHost("http://evil.example", "app.test"));
        assertFalse(SameOriginFilter.isSameHost("null", "app.test"));
        assertFalse(SameOriginFilter.isSameHost("not a url", "app.test"));
    }

    @Test
    void namesTheTimeOfANote() {
        assertTrue(new Note("Text").getCreatedText().matches("\\d{1,2} [A-Z][a-z]{2} \\d{4}, \\d{2}:\\d{2}"));
    }

}
