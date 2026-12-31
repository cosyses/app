package app;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
public class NoteRepository {

    private final JdbcClient database;

    public NoteRepository(JdbcClient database) {
        this.database = database;
    }

    public void add(String text) {
        this.database.sql("INSERT INTO note (text, created) VALUES (:text, :created)")
            .param("text", text)
            .param("created", Timestamp.from(Instant.now()))
            .update();
    }

    public List<Note> latest() {
        return this.database.sql("SELECT text, created FROM note ORDER BY id DESC LIMIT 20")
            .query((row, number) -> new Note(row.getString("text"), row.getTimestamp("created").toInstant()))
            .list();
    }

}
