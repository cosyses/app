package app;

import java.net.URI;
import java.net.URISyntaxException;

public final class SameOrigin {

    private SameOrigin() {
    }

    /** Whether a form was sent by a page of this application, browsers name the origin of every form */
    public static boolean check(String origin, String host) {
        if (origin == null) {
            return true;
        }
        try {
            String authority = new URI(origin).getAuthority();
            return authority != null && authority.equalsIgnoreCase(host);
        } catch (URISyntaxException exception) {
            return false;
        }
    }
}
