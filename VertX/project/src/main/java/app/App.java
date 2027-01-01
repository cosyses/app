package app;

import io.vertx.core.Vertx;
import io.vertx.ext.web.Router;

public final class App {

    private App() {
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8888"));
        Vertx vertx = Vertx.vertx();
        Router router = Router.router(vertx);
        router.get("/").handler(context -> context.end("Java " + System.getProperty("java.version")));
        vertx.createHttpServer().requestHandler(router).listen(port)
            .onSuccess(server -> System.out.println("Listening on port " + server.actualPort()))
            .onFailure(error -> {
                error.printStackTrace();
                System.exit(1);
            });
    }
}
