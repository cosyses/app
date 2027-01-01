package app;

import io.helidon.common.parameters.Parameters;
import io.helidon.http.HeaderNames;
import io.helidon.http.Status;
import io.helidon.webserver.WebServer;
import io.helidon.webserver.http.ServerRequest;
import io.helidon.webserver.http.ServerResponse;

/** Every request has a virtual thread of its own, so the database may block it */
public final class App {

    private final NoteRepository notes;

    private App(NoteRepository notes) {
        this.notes = notes;
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8080"));
        start(port, new NoteRepository(System.getenv("DATABASE_URL")));
    }

    static RunningApp start(int port, NoteRepository notes) {
        App app = new App(notes);
        WebServer server = WebServer.builder()
            .port(port)
            .routing(routing -> routing
                .get("/", app::index)
                .post("/notes", app::add))
            .build()
            .start();
        return new RunningApp(server.port(), server::stop);
    }

    private void index(ServerRequest request, ServerResponse response) {
        response.header(HeaderNames.CONTENT_TYPE, "text/html; charset=utf-8")
            .send(NotesPage.render(notes.database(), notes.latest()));
    }

    private void add(ServerRequest request, ServerResponse response) {
        if (!SameOrigin.check(request.headers().first(HeaderNames.ORIGIN).orElse(null), request.authority())) {
            response.status(Status.FORBIDDEN_403).send();
        } else if (notes.add(request.content().as(Parameters.class).first("text").orElse(null))) {
            response.status(Status.SEE_OTHER_303).header(HeaderNames.LOCATION, "/").send();
        } else {
            response.status(422).header(HeaderNames.CONTENT_TYPE, "text/html; charset=utf-8")
                .send(NotesPage.render(notes.database(), notes.latest(), NotesPage.ERROR));
        }
    }
}
