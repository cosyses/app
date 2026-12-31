package app;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;

import io.quarkus.hibernate.orm.panache.PanacheEntity;
import io.quarkus.panache.common.Sort;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;

@Entity
public class Note extends PanacheEntity {

    private static final DateTimeFormatter FORMAT = DateTimeFormatter.ofPattern("d MMM yyyy, HH:mm", Locale.ENGLISH)
            .withZone(ZoneOffset.UTC);

    @Column(nullable = false, length = 200)
    public String text;

    @Column(nullable = false)
    public Instant created = Instant.now();

    public static List<Note> latest() {
        return Note.<Note> findAll(Sort.descending("id")).page(0, 20).list();
    }

    public String createdText() {
        return FORMAT.format(this.created);
    }

}
