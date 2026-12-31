import { createFileRoute } from '@tanstack/react-router'
import { addNote } from '../server/notes'

export const Route = createFileRoute('/notes')({
  server: {
    handlers: {
      POST: async ({ request }) => {
        const form = await request.formData()
        if (!(await addNote(form.get('text')))) {
          return new Response('A note has 1 to 200 characters', { status: 422 })
        }
        return new Response(null, { status: 303, headers: { Location: '/' } })
      },
    },
  },
})
