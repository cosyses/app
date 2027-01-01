import { Application } from '@hotwired/stimulus'
import NotesController from './controllers/notes_controller'
import './style.css'

const application = Application.start()
application.register('notes', NotesController)
