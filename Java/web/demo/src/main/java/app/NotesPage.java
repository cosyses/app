package app;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;
import java.util.Properties;
import java.util.stream.Collectors;

public final class NotesPage {

    public static final String ERROR = "A note has 1 to 200 characters";

    private static final DateTimeFormatter FORMAT =
        DateTimeFormatter.ofPattern("d MMM yyyy, HH:mm", Locale.ENGLISH).withZone(ZoneOffset.UTC);

    /** Name and version of the framework, written by the build */
    private static final Properties FRAMEWORK = framework();

    private static final String PAGE = """
        <!doctype html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>{name} demo</title>
          <style>
            :root { color-scheme: light dark; }
            body { font: 1rem/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
            dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
            dt { font-weight: 600; }
            dd { margin: 0; }
            form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
            input { flex: 1; min-width: 12rem; }
            input, button { font: inherit; padding: .4rem .6rem; }
            time { opacity: .7; font-size: .875rem; }
          </style>
        </head>
        <body>
          <h1>{name} demo</h1>
          <dl>
            <dt>{name}</dt><dd>{version}</dd>
            <dt>Java</dt><dd>{java}</dd>
            <dt>Database</dt><dd>{database}</dd>
          </dl>
          <h2>Notes</h2>
          <form action="/notes" method="post">
            <label for="text">Note</label>
            <input id="text" name="text" type="text" maxlength="200" required>
            <button>Add</button>
            {error}
          </form>
          <ul>
        {notes}
          </ul>
        </body>
        </html>
        """;

    private NotesPage() {
    }

    public static String render(String database, List<Note> notes) {
        return render(database, notes, null);
    }

    public static String render(String database, List<Note> notes, String error) {
        String items = notes.stream().map(NotesPage::item).collect(Collectors.joining("\n"));
        // The notes come last, so nothing in them is replaced
        return PAGE
            .replace("{name}", FRAMEWORK.getProperty("name"))
            .replace("{version}", FRAMEWORK.getProperty("version"))
            .replace("{java}", System.getProperty("java.version"))
            .replace("{database}", escape(database))
            .replace("{error}", error == null ? "" : "<p>" + escape(error) + "</p>")
            .replace("{notes}", items.isEmpty() ? "    <li>No notes yet.</li>" : items);
    }

    private static String item(Note note) {
        return "    <li>" + escape(note.text()) + " <time datetime=\"" + note.created() + "\">"
            + FORMAT.format(note.created()) + "</time></li>";
    }

    private static String escape(String text) {
        return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    private static Properties framework() {
        Properties properties = new Properties();
        try (var stream = NotesPage.class.getResourceAsStream("/framework.properties")) {
            properties.load(stream);
        } catch (IOException exception) {
            throw new UncheckedIOException(exception);
        }
        return properties;
    }
}
