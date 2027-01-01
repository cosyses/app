package app;

import com.codahale.metrics.health.HealthCheck;
import io.dropwizard.configuration.SubstitutingSourceProvider;
import io.dropwizard.core.Application;
import io.dropwizard.core.Configuration;
import io.dropwizard.core.setup.Bootstrap;
import io.dropwizard.core.setup.Environment;
import io.dropwizard.lifecycle.ServerLifecycleListener;
import java.util.HashMap;
import java.util.Map;
import org.apache.commons.text.StringSubstitutor;
import org.eclipse.jetty.server.Server;
import org.glassfish.jersey.server.ServerProperties;

public class App extends Application<Configuration> {

    private final NoteRepository notes;
    private final Map<String, String> variables;
    private Server server;
    private int port;

    private App(NoteRepository notes, Map<String, String> variables) {
        this.notes = notes;
        this.variables = variables;
    }

    public static void main(String[] args) throws Exception {
        NoteRepository notes = new NoteRepository(System.getenv("DATABASE_URL"));
        new App(notes, System.getenv()).run(args.length > 0 ? args : new String[] {"server", "config.yml"});
    }

    static RunningApp start(int port, NoteRepository notes) throws Exception {
        Map<String, String> variables = new HashMap<>(System.getenv());
        variables.put("PORT", String.valueOf(port));
        variables.put("ADMIN_PORT", "0");
        App app = new App(notes, variables);
        app.run("server", "config.yml");
        return new RunningApp(app.port, app::stop);
    }

    @Override
    public void initialize(Bootstrap<Configuration> bootstrap) {
        bootstrap.setConfigurationSourceProvider(new SubstitutingSourceProvider(
            bootstrap.getConfigurationSourceProvider(), new StringSubstitutor(variables)));
    }

    @Override
    public void run(Configuration configuration, Environment environment) {
        environment.jersey().register(new NoteResource(notes));
        // Otherwise "/" becomes an address with http://, also behind a proxy with HTTPS
        environment.jersey().property(ServerProperties.LOCATION_HEADER_RELATIVE_URI_RESOLUTION_DISABLED, true);
        environment.healthChecks().register("database", new HealthCheck() {
            @Override
            protected Result check() {
                notes.latest();
                return Result.healthy();
            }
        });
        environment.lifecycle().addServerLifecycleListener(new ServerLifecycleListener() {
            @Override
            public void serverStarted(Server started) {
                server = started;
                port = getLocalPort(started);
            }
        });
    }

    private void stop() {
        try {
            server.stop();
        } catch (Exception exception) {
            throw new IllegalStateException(exception);
        }
    }
}
