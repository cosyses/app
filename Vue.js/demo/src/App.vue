<script setup lang="ts">
import { ref, version } from 'vue'
import { addNote, loadNotes } from './notes'

const mode = import.meta.env.MODE
const notes = ref(loadNotes())
const text = ref('')

function add() {
  notes.value = addNote(notes.value, text.value)
  text.value = ''
}
</script>

<template>
  <h1>Vue.js demo</h1>
  <dl>
    <dt>Vue.js</dt>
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
</template>
