package app

import com.zaxxer.hikari.HikariConfig
import com.zaxxer.hikari.HikariDataSource
import java.net.URI
import java.net.URLDecoder
import java.sql.Connection
import java.sql.Timestamp
import java.time.Instant
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

data class Note(val text: String, val created: Instant)

/** Keeps the notes in PostgreSQL (postgresql://user:password@host:port/name), or in H2 in the directory data */
class NoteRepository(databaseUrl: String?) : AutoCloseable {

    private val dataSource = HikariDataSource(configuration(databaseUrl))

    val database: String = dataSource.connection.use { connection ->
        // Applications with real data use migrations (Flyway, Liquibase)
        connection.createStatement().use {
            it.execute(
                "CREATE TABLE IF NOT EXISTS note (id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, " +
                    "text VARCHAR(200) NOT NULL, created TIMESTAMP WITH TIME ZONE NOT NULL)",
            )
        }
        connection.metaData.databaseProductName
    }

    suspend fun add(text: String) = query { connection ->
        connection.prepareStatement("INSERT INTO note (text, created) VALUES (?, ?)").use {
            it.setString(1, text)
            it.setTimestamp(2, Timestamp.from(Instant.now()))
            it.executeUpdate()
        }
    }

    suspend fun latest(): List<Note> = query { connection ->
        connection.prepareStatement("SELECT text, created FROM note ORDER BY id DESC LIMIT 20").use { statement ->
            statement.executeQuery().use { result ->
                buildList {
                    while (result.next()) {
                        add(Note(result.getString("text"), result.getTimestamp("created").toInstant()))
                    }
                }
            }
        }
    }

    override fun close() = dataSource.close()

    /** JDBC blocks its thread, so it gets one that is meant for that */
    private suspend fun <T> query(block: (Connection) -> T): T = withContext(Dispatchers.IO) {
        dataSource.connection.use(block)
    }

    private fun configuration(databaseUrl: String?) = HikariConfig().apply {
        if (databaseUrl.isNullOrEmpty()) {
            jdbcUrl = "jdbc:h2:file:./data/app"
        } else if (databaseUrl.startsWith("jdbc:")) {
            jdbcUrl = databaseUrl
        } else {
            val uri = URI(databaseUrl)
            val (user, secret) = uri.rawUserInfo.split(":", limit = 2).map(::decode)
            jdbcUrl = "jdbc:postgresql://${uri.host}:${uri.port}${uri.rawPath}"
            username = user
            password = secret
        }
    }

    // A plus sign means itself in this part of a URL
    private fun decode(value: String) = URLDecoder.decode(value.replace("+", "%2B"), Charsets.UTF_8)
}
