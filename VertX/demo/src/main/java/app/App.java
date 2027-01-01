package app;

import io.vertx.core.Future;
import io.vertx.core.Vertx;
import io.vertx.core.http.HttpServer;
import io.vertx.ext.web.Router;
import io.vertx.ext.web.RoutingContext;
import io.vertx.ext.web.handler.BodyHandler;

public final class App {

    private final NoteRepository notes;

    private App(NoteRepository notes) {
        this.notes = notes;
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8888"));
        try {
            RunningApp app = start(port, new NoteRepository(System.getenv("DATABASE_URL")));
            System.out.println("Listening on port " + app.port());
        } catch (RuntimeException exception) {
            // The threads of Vert.x would keep the process running
            exception.printStackTrace();
            System.exit(1);
        }
    }

    static RunningApp start(int port, NoteRepository notes) {
        App app = new App(notes);
        Vertx vertx = Vertx.vertx();
        Router router = Router.router(vertx);
        router.get("/").handler(app::index);
        router.post("/notes").handler(BodyHandler.create(false).setBodyLimit(10_000)).handler(app::add);
        HttpServer server = wait(vertx.createHttpServer().requestHandler(router).listen(port));
        return new RunningApp(server.actualPort(), () -> wait(vertx.close()));
    }

    private void index(RoutingContext context) {
        respond(context, 200, null);
    }

    private void add(RoutingContext context) {
        if (!SameOrigin.check(context.request().getHeader("Origin"), context.request().getHeader("Host"))) {
            context.response().setStatusCode(403).end();
            return;
        }
        String text = context.request().getFormAttribute("text");
        context.vertx().executeBlocking(() -> notes.add(text)).onFailure(context::fail).onSuccess(added -> {
            if (added) {
                context.response().setStatusCode(303).putHeader("Location", "/").end();
            } else {
                respond(context, 422, NotesPage.ERROR);
            }
        });
    }

    /** JDBC blocks its thread, which must not be the one that handles all requests */
    private void respond(RoutingContext context, int status, String error) {
        context.vertx().executeBlocking(() -> NotesPage.render(notes.database(), notes.latest(), error))
            .onFailure(context::fail)
            .onSuccess(page -> context.response()
                .setStatusCode(status)
                .putHeader("Content-Type", "text/html; charset=utf-8")
                .end(page));
    }

    private static <T> T wait(Future<T> future) {
        return future.toCompletionStage().toCompletableFuture().join();
    }
}
