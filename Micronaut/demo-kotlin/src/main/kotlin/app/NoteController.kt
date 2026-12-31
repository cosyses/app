package app

import java.net.URI

import io.micronaut.core.version.VersionUtils
import io.micronaut.data.model.Pageable
import io.micronaut.data.model.Sort
import io.micronaut.http.HttpResponse
import io.micronaut.http.MediaType
import io.micronaut.http.annotation.Controller
import io.micronaut.http.annotation.Get
import io.micronaut.http.annotation.Post
import io.micronaut.http.annotation.Produces
import io.micronaut.scheduling.TaskExecutors
import io.micronaut.scheduling.annotation.ExecuteOn
import io.micronaut.views.ModelAndView
import jakarta.transaction.Transactional
import org.hibernate.Session

/** Open, because Micronaut extends the class for the transactions */
@Controller
@ExecuteOn(TaskExecutors.BLOCKING)
@Produces(MediaType.TEXT_HTML)
open class NoteController(private val notes: NoteRepository, private val session: Session) {

    @Get
    @Transactional
    open fun index(): HttpResponse<*> = HttpResponse.ok(page(""))

    @Post(value = "/notes", consumes = [MediaType.APPLICATION_FORM_URLENCODED])
    @Transactional
    open fun add(text: String?): HttpResponse<*> {
        val stripped = text.orEmpty().trim()
        if (stripped.isEmpty() || stripped.length > 200) {
            return HttpResponse.unprocessableEntity<Any>().body(page("A note has 1 to 200 characters"))
        }
        notes.save(Note(stripped))
        return HttpResponse.seeOther<Any>(URI.create("/"))
    }

    private fun page(error: String): ModelAndView<Map<String, Any>> {
        val database = session.doReturningWork { connection -> connection.metaData.databaseProductName }
        return ModelAndView(
            "index",
            mapOf(
                "micronaut" to VersionUtils.getMicronautVersion().orEmpty(),
                "java" to Runtime.version().feature(),
                "database" to database,
                "notes" to notes.findAll(Pageable.from(0, 20, Sort.of(Sort.Order.desc("id")))).content,
                "error" to error
            )
        )
    }

}
