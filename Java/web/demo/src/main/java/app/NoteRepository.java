package app;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import java.net.URI;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/** Keeps the notes in PostgreSQL (postgresql://user:password@host:port/name), or in H2 in the directory data */
public final class NoteRepository implements AutoCloseable {

    private final HikariDataSource dataSource;
    private final String database;

    public NoteRepository(String databaseUrl) {
        dataSource = new HikariDataSource(configuration(databaseUrl));
        try (var connection = dataSource.getConnection(); var statement = connection.createStatement()) {
            // Applications with real data use migrations (Flyway, Liquibase)
            statement.execute("CREATE TABLE IF NOT EXISTS note (id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, "
                + "text VARCHAR(200) NOT NULL, created TIMESTAMP WITH TIME ZONE NOT NULL)");
            database = connection.getMetaData().getDatabaseProductName();
        } catch (SQLException exception) {
            throw new IllegalStateException("The database can not be used", exception);
        }
    }

    public String database() {
        return database;
    }

    /** Returns false if the text is missing, empty or too long */
    public boolean add(String text) {
        if (text == null || text.isBlank() || text.strip().length() > 200) {
            return false;
        }
        try (var connection = dataSource.getConnection();
                var statement = connection.prepareStatement("INSERT INTO note (text, created) VALUES (?, ?)")) {
            statement.setString(1, text.strip());
            statement.setTimestamp(2, Timestamp.from(Instant.now()));
            statement.executeUpdate();
            return true;
        } catch (SQLException exception) {
            throw new IllegalStateException("The note can not be saved", exception);
        }
    }

    public List<Note> latest() {
        try (var connection = dataSource.getConnection();
                var statement = connection.prepareStatement(
                    "SELECT text, created FROM note ORDER BY id DESC LIMIT 20");
                var result = statement.executeQuery()) {
            List<Note> notes = new ArrayList<>();
            while (result.next()) {
                notes.add(new Note(result.getString("text"), result.getTimestamp("created").toInstant()));
            }
            return notes;
        } catch (SQLException exception) {
            throw new IllegalStateException("The notes can not be read", exception);
        }
    }

    @Override
    public void close() {
        dataSource.close();
    }

    private static HikariConfig configuration(String databaseUrl) {
        HikariConfig configuration = new HikariConfig();
        if (databaseUrl == null || databaseUrl.isEmpty()) {
            configuration.setJdbcUrl("jdbc:h2:file:./data/app");
        } else if (databaseUrl.startsWith("jdbc:")) {
            configuration.setJdbcUrl(databaseUrl);
        } else {
            URI uri = URI.create(databaseUrl);
            String[] login = uri.getRawUserInfo().split(":", 2);
            configuration.setJdbcUrl(
                "jdbc:postgresql://" + uri.getHost() + ":" + uri.getPort() + uri.getRawPath());
            configuration.setUsername(decode(login[0]));
            configuration.setPassword(login.length > 1 ? decode(login[1]) : "");
        }
        return configuration;
    }

    /** A plus sign means itself in this part of a URL */
    private static String decode(String value) {
        return URLDecoder.decode(value.replace("+", "%2B"), StandardCharsets.UTF_8);
    }
}
