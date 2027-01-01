package app

import grails.gorm.transactions.ReadOnly
import grails.gorm.transactions.Transactional

class NoteController {

    static allowedMethods = [save: 'POST']

    @ReadOnly
    def index() {
        render view: '/note/index', model: page()
    }

    @Transactional
    def save() {
        // Binding removes spaces around the text and makes an empty one null
        def note = new Note()
        bindData(note, params, [include: ['text']])
        if (note.save(flush: true)) {
            response.setHeader('Location', '/')
            render status: 303, text: ''
        } else {
            render view: '/note/index', model: page('A note has 1 to 200 characters'), status: 422
        }
    }

    private Map page(String error = null) {
        [notes: Note.list(sort: 'id', order: 'desc', max: 20), error: error, database: database()]
    }

    private String database() {
        Note.withSession { session ->
            session.doReturningWork { connection -> connection.metaData.databaseProductName }
        }
    }
}
