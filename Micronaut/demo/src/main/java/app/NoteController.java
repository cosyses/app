package app;

import java.net.URI;
import java.util.Map;

import io.micronaut.core.annotation.Nullable;
import io.micronaut.core.version.VersionUtils;
import io.micronaut.data.model.Pageable;
import io.micronaut.data.model.Sort;
import io.micronaut.http.HttpResponse;
import io.micronaut.http.MediaType;
import io.micronaut.http.annotation.Controller;
import io.micronaut.http.annotation.Get;
import io.micronaut.http.annotation.Post;
import io.micronaut.http.annotation.Produces;
import io.micronaut.scheduling.TaskExecutors;
import io.micronaut.scheduling.annotation.ExecuteOn;
import io.micronaut.views.ModelAndView;
import jakarta.transaction.Transactional;
import org.hibernate.Session;

@Controller
@ExecuteOn(TaskExecutors.BLOCKING)
@Produces(MediaType.TEXT_HTML)
public class NoteController {

    private final NoteRepository notes;

    private final Session session;

    public NoteController(NoteRepository notes, Session session) {
        this.notes = notes;
        this.session = session;
    }

    @Get
    @Transactional
    public HttpResponse<?> index() {
        return HttpResponse.ok(page(""));
    }

    @Post(value = "/notes", consumes = MediaType.APPLICATION_FORM_URLENCODED)
    @Transactional
    public HttpResponse<?> add(@Nullable String text) {
        String stripped = text == null ? "" : text.strip();
        if (stripped.isEmpty() || stripped.length() > 200) {
            return HttpResponse.unprocessableEntity().body(page("A note has 1 to 200 characters"));
        }
        Note note = new Note();
        note.setText(stripped);
        this.notes.save(note);
        return HttpResponse.seeOther(URI.create("/"));
    }

    private ModelAndView<Map<String, Object>> page(String error) {
        String database = this.session
            .doReturningWork((connection) -> connection.getMetaData().getDatabaseProductName());
        return new ModelAndView<>("index", Map.of(
            "micronaut", VersionUtils.getMicronautVersion(),
            "java", Runtime.version().feature(),
            "database", database,
            "notes", this.notes.findAll(Pageable.from(0, 20, Sort.of(Sort.Order.desc("id")))).getContent(),
            "error", error));
    }

}
