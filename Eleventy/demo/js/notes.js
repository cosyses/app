const key = 'notes'
const input = document.querySelector('#text')
const list = document.querySelector('#notes')
const template = document.querySelector('#note')

// The notes of this browser, an application with a backend would fetch them
function loadNotes() {
  try {
    return JSON.parse(localStorage.getItem(key) ?? '[]')
  } catch {
    return []
  }
}

function show(notes) {
  const items = notes.map((note) => {
    const item = template.content.cloneNode(true)
    item.querySelector('span').textContent = note.text
    const time = item.querySelector('time')
    time.dateTime = note.created
    time.textContent = new Date(note.created).toLocaleString()
    return item
  })
  list.replaceChildren(...items)
  if (items.length === 0) {
    list.innerHTML = '<li>No notes yet.</li>'
  }
}

document.querySelector('#form').addEventListener('submit', (event) => {
  event.preventDefault()
  const text = input.value.trim()
  if (text !== '') {
    const notes = [{ text, created: new Date().toISOString() }, ...loadNotes()].slice(0, 20)
    localStorage.setItem(key, JSON.stringify(notes))
    show(notes)
  }
  input.value = ''
})

show(loadNotes())
