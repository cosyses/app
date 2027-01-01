package app;

import io.helidon.webserver.WebServer;

public final class App {

    private App() {
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "8080"));
        WebServer.builder()
            .port(port)
            .routing(routing -> routing.get("/", (request, response) ->
                response.send("Java " + System.getProperty("java.version"))))
            .build()
            .start();
    }
}
