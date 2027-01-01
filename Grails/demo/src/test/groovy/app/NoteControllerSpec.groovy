package app

import grails.testing.gorm.DataTest
import grails.testing.web.controllers.ControllerUnitTest
import spock.lang.Specification

class NoteControllerSpec extends Specification implements ControllerUnitTest<NoteController>, DataTest {

    def setupSpec() {
        mockDomain Note
    }

    def 'adds a note'() {
        when:
        request.method = 'POST'
        params.text = ' First note '
        controller.save()

        then:
        response.status == 303
        response.getHeader('Location') == '/'
        Note.list()*.text == ['First note']
    }

    def 'refuses a note with #length characters'() {
        expect:
        !new Note(text: 'a' * length).validate(['text'])

        where:
        length << [0, 201]
    }
}
