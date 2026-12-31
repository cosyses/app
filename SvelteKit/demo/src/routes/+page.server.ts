import { fail, redirect, VERSION } from '@sveltejs/kit';
import { addNote, databaseName, latestNotes } from '#lib/server/notes.js';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async () => ({
	version: VERSION,
	node: process.versions.node,
	database: databaseName(),
	notes: await latestNotes()
});

// In production SvelteKit refuses forms that were sent by another site
export const actions: Actions = {
	default: async ({ request }) => {
		const data = await request.formData();
		if (!(await addNote(data.get('text')))) {
			return fail(422, { error: 'A note has 1 to 200 characters' });
		}
		redirect(303, '/');
	}
};
