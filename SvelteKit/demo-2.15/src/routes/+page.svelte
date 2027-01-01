<script lang="ts">
	import { enhance } from '$app/forms';
	import type { ActionData, PageData } from './$types';
	import './style.css';

	let { data, form }: { data: PageData; form: ActionData } = $props();
</script>

<svelte:head>
	<title>SvelteKit demo</title>
</svelte:head>

<h1>SvelteKit demo</h1>
<dl>
	<dt>SvelteKit</dt><dd>{data.version}</dd>
	<dt>Node.js</dt><dd>{data.node}</dd>
	<dt>Database</dt><dd>{data.database}</dd>
</dl>
<h2>Notes</h2>
<!-- Works without JavaScript too, enhance adds the note without loading the page again -->
<form
	method="POST"
	use:enhance={({ formElement }) => async ({ result, update }) => {
		await update();
		if (result.type === 'redirect') formElement.reset();
	}}
>
	<label for="text">Note</label>
	<input id="text" name="text" type="text" maxlength="200" required />
	<button>Add</button>
</form>
{#if form?.error}
	<p role="alert">{form.error}</p>
{/if}
<ul>
	{#each data.notes as note (note.id)}
		<li>{note.text} <time datetime={note.created}>{note.created.slice(0, 16).replace('T', ' ')}</time></li>
	{:else}
		<li>No notes yet.</li>
	{/each}
</ul>
