package app;

import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;

import javax.sql.DataSource;

import jakarta.annotation.Resource;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.enterprise.event.Observes;
import jakarta.enterprise.event.Startup;

/**
 * Creates the table of the demo, applications with real data use migrations (Flyway, Liquibase). EclipseLink could create
 * it, too, but its statements fail in PostgreSQL and in current versions of H2.
 */
@ApplicationScoped
public class Schema {

    @Resource(lookup = "java:global/jdbc/app")
    private DataSource dataSource;

    void create(@Observes Startup event) throws SQLException {
        try (Connection connection = this.dataSource.getConnection(); Statement statement = connection.createStatement()) {
            statement.execute("CREATE SEQUENCE IF NOT EXISTS note_id");
            statement.execute("CREATE TABLE IF NOT EXISTS note (id BIGINT PRIMARY KEY, text VARCHAR(200) NOT NULL, "
                + "created TIMESTAMP NOT NULL)");
        }
    }

}
