package app;

import jakarta.ws.rs.FormParam;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.HeaderParam;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.Response;
import java.net.URI;

@Path("/")
@Produces("text/html; charset=utf-8")
public class NoteResource {

    private final NoteRepository notes;

    public NoteResource(NoteRepository notes) {
        this.notes = notes;
    }

    @GET
    public String index() {
        return NotesPage.render(notes.database(), notes.latest());
    }

    @POST
    @Path("notes")
    public Response add(
            @FormParam("text") String text, @HeaderParam("Origin") String origin, @HeaderParam("Host") String host) {
        if (!SameOrigin.check(origin, host)) {
            return Response.status(Response.Status.FORBIDDEN).build();
        }
        if (notes.add(text)) {
            return Response.seeOther(URI.create("/")).build();
        }
        return Response.status(422)
            .entity(NotesPage.render(notes.database(), notes.latest(), NotesPage.ERROR))
            .build();
    }
}
