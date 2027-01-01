package app;

/** The started server: its port, which is a free one if the application was started with port 0, and how to stop it */
public record RunningApp(int port, Runnable stop) {
}
