package app;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

public class Note {

    private static final DateTimeFormatter FORMAT = DateTimeFormatter.ofPattern("d MMM yyyy, HH:mm", Locale.ENGLISH)
        .withZone(ZoneOffset.UTC);

    private final String text;

    private final Instant created;

    public Note(String text, Instant created) {
        this.text = text;
        this.created = created;
    }

    public String getText() {
        return this.text;
    }

    public Instant getCreated() {
        return this.created;
    }

    public String getCreatedText() {
        return FORMAT.format(this.created);
    }

}
