package app

/** Refuses forms of other sites, browsers send the origin of the page with every form */
class SameOriginInterceptor {

    SameOriginInterceptor() {
        match(controller: 'note', action: 'save')
    }

    boolean before() {
        def origin = request.getHeader('Origin')
        if (origin && origin.replaceFirst('^https?://', '') != request.getHeader('Host')) {
            render status: 403, text: 'Forbidden'
            return false
        }
        true
    }
}
