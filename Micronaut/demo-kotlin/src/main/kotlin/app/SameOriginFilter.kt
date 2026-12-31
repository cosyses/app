package app

import java.net.URI

import io.micronaut.http.HttpHeaders
import io.micronaut.http.HttpMethod
import io.micronaut.http.HttpRequest
import io.micronaut.http.HttpResponse
import io.micronaut.http.HttpStatus
import io.micronaut.http.annotation.RequestFilter
import io.micronaut.http.annotation.ServerFilter

/**
 * Refuses forms sent by pages of other sites. Applications with a login use Micronaut Security, which has its own
 * protection.
 */
@ServerFilter(ServerFilter.MATCH_ALL_PATTERN)
class SameOriginFilter {

    @RequestFilter
    fun filter(request: HttpRequest<*>): HttpResponse<*>? {
        val origin = request.headers.get(HttpHeaders.ORIGIN) ?: return null
        if (request.method == HttpMethod.POST && !isSameHost(origin, request.headers.get(HttpHeaders.HOST))) {
            return HttpResponse.status<Any>(HttpStatus.FORBIDDEN)
        }
        return null
    }

    private fun isSameHost(origin: String, host: String?): Boolean =
        try {
            URI.create(origin).authority?.equals(host, ignoreCase = true) ?: false
        } catch (_: IllegalArgumentException) {
            false
        }

}
