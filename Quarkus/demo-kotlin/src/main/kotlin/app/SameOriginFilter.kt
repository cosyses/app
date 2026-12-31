package app

import java.net.URI

import jakarta.ws.rs.container.ContainerRequestContext
import jakarta.ws.rs.container.ContainerRequestFilter
import jakarta.ws.rs.core.Response
import jakarta.ws.rs.ext.Provider

/** Refuses forms sent by pages of other sites. Applications with a login use the extension quarkus-rest-csrf. */
@Provider
class SameOriginFilter : ContainerRequestFilter {

    override fun filter(request: ContainerRequestContext) {
        val origin = request.getHeaderString("Origin") ?: return
        if (request.method == "POST" && !isSameHost(origin, request.getHeaderString("Host"))) {
            request.abortWith(Response.status(Response.Status.FORBIDDEN).build())
        }
    }

    private fun isSameHost(origin: String, host: String?): Boolean =
        try {
            URI.create(origin).authority?.equals(host, ignoreCase = true) ?: false
        } catch (_: IllegalArgumentException) {
            false
        }

}
