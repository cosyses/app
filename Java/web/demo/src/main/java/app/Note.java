package app;

import java.time.Instant;

public record Note(String text, Instant created) {
}
