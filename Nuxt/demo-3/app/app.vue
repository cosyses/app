<script setup lang="ts">
import './style.css'

const { versions } = useNuxtApp()
const { data, error } = await useFetch('/api/notes')
if (error.value) {
  throw createError({ statusCode: 500, statusMessage: 'The notes could not be loaded', fatal: true })
}

useHead({ title: 'Nuxt demo', htmlAttrs: { lang: 'en' } })
</script>

<template>
  <div>
    <h1>Nuxt demo</h1>
    <dl>
      <dt>Nuxt</dt><dd>{{ versions.nuxt }}</dd>
      <dt>Vue.js</dt><dd>{{ versions.vue }}</dd>
      <dt>Database</dt><dd>{{ data?.database }}</dd>
    </dl>
    <h2>Notes</h2>
    <form action="/notes" method="post">
      <label for="text">Note</label>
      <input id="text" name="text" type="text" maxlength="200" required>
      <button>Add</button>
    </form>
    <ul>
      <li v-for="note in data?.notes" :key="note.id">
        {{ note.text }} <time :datetime="note.created">{{ note.created.slice(0, 16).replace('T', ' ') }}</time>
      </li>
      <li v-if="!data?.notes.length">No notes yet.</li>
    </ul>
  </div>
</template>
