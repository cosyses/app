import { fail, redirect } from '@sveltejs/kit';
import { readFileSync } from 'node:fs';
import { addNote, databaseName, latestNotes } from '$lib/server/notes';
import type { Actions, PageServerLoad } from './$types';

// SvelteKit 1.0 does not export its version
const { version } = JSON.parse(readFileSync('node_modules/@sveltejs/kit/package.json', 'utf8')) as {
	version: string;
};

export const load: PageServerLoad = async () => ({
	version,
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
		throw redirect(303, '/');
	}
};
