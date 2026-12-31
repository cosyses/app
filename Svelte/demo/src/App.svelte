<script lang="ts">
  import { version } from 'svelte/package.json'
  import { addNote, loadNotes } from './notes'

  const mode = import.meta.env.MODE
  let notes = $state.raw(loadNotes())
  let text = $state('')

  function add(event: SubmitEvent) {
    event.preventDefault()
    notes = addNote(notes, text)
    text = ''
  }
</script>

<h1>Svelte demo</h1>
<dl>
  <dt>Svelte</dt>
  <dd>{version}</dd>
  <dt>Mode</dt>
  <dd>{mode}</dd>
</dl>
<h2>Notes</h2>
<form onsubmit={add}>
  <label for="text">Note</label>
  <input id="text" bind:value={text} type="text" maxlength="200" required />
  <button>Add</button>
</form>
<ul>
  {#each notes as note (note.id)}
    <li>{note.text} <time datetime={note.created}>{new Date(note.created).toLocaleString()}</time></li>
  {:else}
    <li>No notes yet.</li>
  {/each}
</ul>
