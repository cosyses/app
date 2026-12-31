<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { version } from 'vitepress/package.json'
import { addNote, loadNotes, type Note } from './notes'

const mode = import.meta.env.MODE
const notes = ref<Note[]>([])
const text = ref('')

// The page is built without a browser, which has the notes
onMounted(() => {
  notes.value = loadNotes()
})

function add() {
  notes.value = addNote(notes.value, text.value)
  text.value = ''
}
</script>

# VitePress demo

<dl>
  <dt>VitePress</dt>
  <dd>{{ version }}</dd>
  <dt>Mode</dt>
  <dd>{{ mode }}</dd>
</dl>

<h2>Notes</h2>

<form @submit.prevent="add">
  <label for="text">Note</label>
  <input id="text" v-model="text" type="text" maxlength="200" required />
  <button>Add</button>
</form>
<ul>
  <li v-for="note in notes" :key="note.id">
    {{ note.text }} <time :datetime="note.created">{{ new Date(note.created).toLocaleString() }}</time>
  </li>
  <li v-if="notes.length === 0">No notes yet.</li>
</ul>

<style scoped>
dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
dt { font-weight: 600; }
dd { margin: 0; }
form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; margin-top: 1rem; }
input { flex: 1; min-width: 12rem; }
input, button { padding: .4rem .6rem; border: 1px solid var(--vp-c-border); border-radius: 4px; }
time { opacity: .7; font-size: .875rem; }
</style>
