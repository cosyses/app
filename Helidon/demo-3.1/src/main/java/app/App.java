package app;

import io.helidon.common.http.FormParams;
import io.helidon.webserver.Routing;
import io.helidon.webserver.ServerRequest;
import io.helidon.webserver.ServerResponse;
import io.helidon.webserver.WebServer;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** The database blocks its thread, which must not be one of the few that handle all requests */
public final class App {

    private final NoteRepository notes;
    private final ExecutorService executor = Executors.newFixedThreadPool(10);

    private App(NoteRepository notes) {
        this.notes = notes;
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8080"));
        start(port, new NoteRepository(System.getenv("DATABASE_URL")));
    }

    static RunningApp start(int port, NoteRepository notes) {
        App app = new App(notes);
        Routing routing = Routing.builder()
            .get("/", app::index)
            .post("/notes", app::add)
            .build();
        WebServer server = WebServer.builder(routing).port(port).build().start().await();
        return new RunningApp(server.port(), () -> {
            server.shutdown().await();
            app.executor.shutdown();
        });
    }

    private void index(ServerRequest request, ServerResponse response) {
        run(request, () -> page(response, 200, null));
    }

    private void add(ServerRequest request, ServerResponse response) {
        if (!SameOrigin.check(
                request.headers().first("Origin").orElse(null), request.headers().first("Host").orElse(null))) {
            response.status(403).send();
            return;
        }
        request.content().as(FormParams.class)
            .thenAccept(form -> run(request, () -> {
                if (notes.add(form.first("text").orElse(null))) {
                    response.status(303).addHeader("Location", "/").send();
                } else {
                    page(response, 422, NotesPage.ERROR);
                }
            }))
            .exceptionally(exception -> {
                request.next(exception);
                return null;
            });
    }

    private void page(ServerResponse response, int status, String error) {
        response.status(status)
            .addHeader("Content-Type", "text/html; charset=utf-8")
            .send(NotesPage.render(notes.database(), notes.latest(), error));
    }

    private void run(ServerRequest request, Runnable answer) {
        executor.execute(() -> {
            try {
                answer.run();
            } catch (RuntimeException exception) {
                request.next(exception);
            }
        });
    }
}
