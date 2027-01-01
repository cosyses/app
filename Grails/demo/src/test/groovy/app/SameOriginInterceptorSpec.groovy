package app

import grails.testing.web.interceptor.InterceptorUnitTest
import spock.lang.Specification

class SameOriginInterceptorSpec extends Specification implements InterceptorUnitTest<SameOriginInterceptor> {

    def 'a form of #origin is allowed: #allowed'() {
        when:
        request.addHeader('Host', 'localhost:8080')
        request.addHeader('Origin', origin)

        then:
        interceptor.before() == allowed

        where:
        origin                  | allowed
        'http://localhost:8080' | true
        'http://evil.example'   | false
        'null'                  | false
    }
}
