package app;

import io.javalin.Javalin;
import io.javalin.http.Context;
import io.javalin.http.HttpStatus;

public final class App {

    private final NoteRepository notes;

    private App(NoteRepository notes) {
        this.notes = notes;
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "7070"));
        start(port, new NoteRepository(System.getenv("DATABASE_URL")));
    }

    static RunningApp start(int port, NoteRepository notes) {
        App app = new App(notes);
        Javalin server = Javalin.create(config -> {
            config.routes.get("/", app::index);
            config.routes.post("/notes", app::add);
        }).start(port);
        return new RunningApp(server.port(), server::stop);
    }

    private void index(Context context) {
        context.html(NotesPage.render(notes.database(), notes.latest()));
    }

    private void add(Context context) {
        if (!SameOrigin.check(context.header("Origin"), context.header("Host"))) {
            context.status(HttpStatus.FORBIDDEN);
        } else if (notes.add(context.formParam("text"))) {
            context.redirect("/", HttpStatus.SEE_OTHER);
        } else {
            context.status(422).html(NotesPage.render(notes.database(), notes.latest(), NotesPage.ERROR));
        }
    }
}
