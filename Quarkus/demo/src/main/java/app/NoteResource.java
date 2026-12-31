package app;

import java.net.URI;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.List;

import javax.sql.DataSource;

import org.jboss.resteasy.reactive.RestForm;

import io.quarkus.qute.CheckedTemplate;
import io.quarkus.qute.TemplateInstance;
import io.quarkus.runtime.Quarkus;
import jakarta.inject.Inject;
import jakarta.transaction.Transactional;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

@Path("/")
@Produces(MediaType.TEXT_HTML)
public class NoteResource {

    @CheckedTemplate
    static class Templates {

        static native TemplateInstance index(String quarkus, int java, String database, List<Note> notes, String error);

    }

    @Inject
    DataSource dataSource;

    @GET
    @Transactional
    public String index() throws SQLException {
        return page("");
    }

    @POST
    @Path("notes")
    @Transactional
    public Response add(@RestForm String text) throws SQLException {
        String stripped = text == null ? "" : text.strip();
        if (stripped.isEmpty() || stripped.length() > 200) {
            return Response.status(422).entity(page("A note has 1 to 200 characters")).build();
        }
        Note note = new Note();
        note.text = stripped;
        note.persist();
        return Response.seeOther(URI.create("/")).build();
    }

    private String page(String error) throws SQLException {
        try (Connection connection = this.dataSource.getConnection()) {
            return Templates.index(Quarkus.class.getPackage().getImplementationVersion(), Runtime.version().feature(),
                    connection.getMetaData().getDatabaseProductName(), Note.latest(), error).render();
        }
    }

}
