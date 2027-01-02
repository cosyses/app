package app;

import io.javalin.Javalin;

public final class App {

    private App() {
    }

    public static void main(String[] args) {
        int port = Integer.parseInt(System.getenv().getOrDefault("PORT", "7070"));
        Javalin.create()
            .get("/", context -> context.result("Java " + System.getProperty("java.version")))
            .start(port);
    }
}
