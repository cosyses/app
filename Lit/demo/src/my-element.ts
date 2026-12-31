import { LitElement, html, unsafeCSS } from 'lit'
import { customElement, state } from 'lit/decorators.js'
// The package does not export the file, so by its path
import { version } from '../node_modules/lit/package.json'
import style from './index.css?inline'
import { addNote, loadNotes } from './notes'

@customElement('my-element')
export class MyElement extends LitElement {
  // The style sheet of the page does not reach into the element
  static styles = unsafeCSS(style)

  @state()
  private notes = loadNotes()

  render() {
    return html`
      <h1>Lit demo</h1>
      <dl>
        <dt>Lit</dt>
        <dd>${version}</dd>
        <dt>Mode</dt>
        <dd>${import.meta.env.MODE}</dd>
      </dl>
      <h2>Notes</h2>
      <form @submit=${this.add}>
        <label for="text">Note</label>
        <input id="text" name="text" type="text" maxlength="200" required />
        <button>Add</button>
      </form>
      <ul>
        ${this.notes.map(
          (note) => html`
            <li>${note.text} <time datetime=${note.created}>${new Date(note.created).toLocaleString()}</time></li>
          `,
        )}
        ${this.notes.length === 0 ? html`<li>No notes yet.</li>` : ''}
      </ul>
    `
  }

  private add(event: SubmitEvent) {
    event.preventDefault()
    const form = event.target as HTMLFormElement
    this.notes = addNote(this.notes, String(new FormData(form).get('text')))
    form.reset()
  }
}

declare global {
  interface HTMLElementTagNameMap {
    'my-element': MyElement
  }
}
