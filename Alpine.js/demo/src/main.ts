import Alpine from 'alpinejs'
import { version } from 'alpinejs/package.json'
import { addNote, loadNotes } from './notes'
import './style.css'

Alpine.data('notes', () => ({
  version,
  notes: loadNotes(),
  text: '',

  add() {
    this.notes = addNote(this.notes, this.text)
    this.text = ''
  },
}))

Alpine.start()
