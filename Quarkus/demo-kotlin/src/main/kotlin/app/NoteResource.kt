package app

import java.net.URI

import javax.sql.DataSource

import io.quarkus.qute.CheckedTemplate
import io.quarkus.qute.TemplateInstance
import io.quarkus.runtime.Quarkus
import jakarta.transaction.Transactional
import jakarta.ws.rs.GET
import jakarta.ws.rs.POST
import jakarta.ws.rs.Path
import jakarta.ws.rs.Produces
import jakarta.ws.rs.core.MediaType
import jakarta.ws.rs.core.Response
import org.jboss.resteasy.reactive.RestForm

@Path("/")
@Produces(MediaType.TEXT_HTML)
class NoteResource(private val dataSource: DataSource) {

    @CheckedTemplate
    object Templates {

        @JvmStatic
        external fun index(
            quarkus: String,
            java: Int,
            database: String,
            notes: List<@JvmSuppressWildcards Note>,
            error: String
        ): TemplateInstance

    }

    @GET
    @Transactional
    fun index(): String = page("")

    @POST
    @Path("notes")
    @Transactional
    fun add(@RestForm text: String?): Response {
        val stripped = text.orEmpty().trim()
        if (stripped.isEmpty() || stripped.length > 200) {
            return Response.status(422).entity(page("A note has 1 to 200 characters")).build()
        }
        val note = Note()
        note.text = stripped
        note.persist()
        return Response.seeOther(URI.create("/")).build()
    }

    private fun page(error: String): String {
        val database = dataSource.connection.use { it.metaData.databaseProductName }
        return Templates.index(
            Quarkus::class.java.`package`.implementationVersion,
            Runtime.version().feature(),
            database,
            Note.latest(),
            error
        ).render()
    }

}
