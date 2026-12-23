export default defineEventHandler(async (event) => {
  if (!isSameOrigin(getHeader(event, 'origin'), getHeader(event, 'host'))) {
    throw createError({ statusCode: 403 })
  }
  const body = await readBody<{ text?: string } | undefined>(event)
  if (!(await addNote(body?.text))) {
    throw createError({ statusCode: 422, statusMessage: 'A note has 1 to 200 characters' })
  }
  return sendRedirect(event, '/', 303)
})
