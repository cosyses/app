import { Controller } from '@hotwired/stimulus'
import { version } from '@hotwired/stimulus/package.json'
import { addNote, loadNotes } from '../notes'

export default class extends Controller {
  static targets = ['version', 'text', 'list', 'item']
  declare readonly versionTarget: HTMLElement
  declare readonly textTarget: HTMLInputElement
  declare readonly listTarget: HTMLElement
  declare readonly itemTarget: HTMLTemplateElement

  private notes = loadNotes()

  connect() {
    this.versionTarget.textContent = version
    this.show()
  }

  add() {
    this.notes = addNote(this.notes, this.textTarget.value)
    this.textTarget.value = ''
    this.show()
  }

  private show() {
    const items = this.notes.map((note) => {
      const item = this.itemTarget.content.cloneNode(true) as DocumentFragment
      item.querySelector('span')!.textContent = note.text
      const time = item.querySelector('time')!
      time.dateTime = note.created
      time.textContent = new Date(note.created).toLocaleString()
      return item
    })
    this.listTarget.replaceChildren(...items)
    if (items.length === 0) {
      this.listTarget.innerHTML = '<li>No notes yet.</li>'
    }
  }
}
