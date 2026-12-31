package app;

import java.net.URI;

import io.micronaut.core.annotation.Nullable;
import io.micronaut.http.HttpHeaders;
import io.micronaut.http.HttpMethod;
import io.micronaut.http.HttpRequest;
import io.micronaut.http.HttpResponse;
import io.micronaut.http.HttpStatus;
import io.micronaut.http.annotation.RequestFilter;
import io.micronaut.http.annotation.ServerFilter;

/**
 * Refuses forms sent by pages of other sites. Applications with a login use Micronaut Security, which has its own
 * protection.
 */
@ServerFilter(ServerFilter.MATCH_ALL_PATTERN)
public class SameOriginFilter {

    @RequestFilter
    @Nullable
    public HttpResponse<?> filter(HttpRequest<?> request) {
        String origin = request.getHeaders().get(HttpHeaders.ORIGIN);
        if (request.getMethod() == HttpMethod.POST && origin != null
            && !isSameHost(origin, request.getHeaders().get(HttpHeaders.HOST))) {
            return HttpResponse.status(HttpStatus.FORBIDDEN);
        }
        return null;
    }

    private static boolean isSameHost(String origin, String host) {
        try {
            String authority = URI.create(origin).getAuthority();
            return authority != null && authority.equalsIgnoreCase(host);
        } catch (IllegalArgumentException ex) {
            return false;
        }
    }

}
