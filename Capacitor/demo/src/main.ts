import { Capacitor } from '@capacitor/core'
import { initialize } from '@ionic/core/components'
import { defineCustomElement as defineApp } from '@ionic/core/components/ion-app.js'
import { defineCustomElement as defineButton } from '@ionic/core/components/ion-button.js'
import { defineCustomElement as defineContent } from '@ionic/core/components/ion-content.js'
import { defineCustomElement as defineHeader } from '@ionic/core/components/ion-header.js'
import { defineCustomElement as defineInput } from '@ionic/core/components/ion-input.js'
import { defineCustomElement as defineItem } from '@ionic/core/components/ion-item.js'
import { defineCustomElement as defineLabel } from '@ionic/core/components/ion-label.js'
import { defineCustomElement as defineList } from '@ionic/core/components/ion-list.js'
import { defineCustomElement as defineTitle } from '@ionic/core/components/ion-title.js'
import { defineCustomElement as defineToolbar } from '@ionic/core/components/ion-toolbar.js'
import '@ionic/core/css/core.css'
import '@ionic/core/css/normalize.css'
import '@ionic/core/css/structure.css'
import '@ionic/core/css/typography.css'
import '@ionic/core/css/padding.css'
import '@ionic/core/css/palettes/dark.system.css'
import './style.css'
import { version } from '@capacitor/core/package.json'
import { addNote, loadNotes } from './notes'
import type { Note } from './notes'

// Only the components the page uses
initialize()
for (const define of [
  defineApp,
  defineButton,
  defineContent,
  defineHeader,
  defineInput,
  defineItem,
  defineLabel,
  defineList,
  defineTitle,
  defineToolbar,
]) {
  define()
}

const element = <T extends Element = HTMLElement>(id: string) =>
  document.querySelector<T>(`#${id}`)!

function showNotes(notes: Note[]) {
  const items = notes.map((note) => {
    const item = document.createElement('ion-item')
    const label = document.createElement('ion-label')
    const text = document.createElement('div')
    const time = document.createElement('time')
    text.textContent = note.text
    time.dateTime = note.created
    time.textContent = new Date(note.created).toLocaleString()
    label.append(text, time)
    item.append(label)
    return item
  })
  element('notes').replaceChildren(...items)
  element('empty').hidden = notes.length > 0
}

element('capacitor').textContent = version
element('platform').textContent = Capacitor.getPlatform()

element('form').addEventListener('submit', async (event) => {
  event.preventDefault()
  const input = element<HTMLIonInputElement>('text')
  showNotes(await addNote(String(input.value ?? '')))
  input.value = ''
})

showNotes(await loadNotes())
