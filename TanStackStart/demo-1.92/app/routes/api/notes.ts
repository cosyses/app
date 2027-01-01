import { createAPIFileRoute } from '@tanstack/start/api'
import { addNote } from '../../server/notes'

export const APIRoute = createAPIFileRoute('/api/notes')({
  POST: async ({ request }) => {
    // This version does not refuse forms that were sent by another site itself. Behind a server with HTTPS, the address
    // of the request is not the one in the browser
    const origin = request.headers.get('Origin')
    if (origin && origin !== (process.env.ORIGIN || new URL(request.url).origin)) {
      return new Response('Forbidden', { status: 403 })
    }
    const form = await request.formData()
    if (!(await addNote(form.get('text')))) {
      return new Response('A note has 1 to 200 characters', { status: 422 })
    }
    return new Response(null, { status: 303, headers: { Location: '/' } })
  },
})
