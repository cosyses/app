import Note from '#models/note'
import env from '#start/env'
import testUtils from '@adonisjs/core/services/test_utils'
import { test } from '@japa/runner'

const url = `http://${env.get('HOST')}:${env.get('PORT')}`

/** Sends the form with the cookies and the token of its page */
async function post(text: string) {
  const page = await fetch(url)
  const cookie = page.headers
    .getSetCookie()
    .map((value) => value.split(';')[0])
    .join('; ')
  const token = /name='_csrf' value='([^']+)'/.exec(await page.text())?.[1] ?? ''
  return fetch(`${url}/notes`, {
    method: 'POST',
    body: new URLSearchParams({ text, _csrf: token }),
    headers: { cookie },
    redirect: 'manual',
  })
}

test.group('Notes', (group) => {
  group.each.setup(() => testUtils.db().truncate())

  test('adds a note', async ({ assert }) => {
    const answer = await post('First <note>')
    assert.equal(answer.status, 302)
    const page = await fetch(url)
    assert.include(await page.text(), 'First &lt;note&gt;')
  })

  test('refuses an empty note', async ({ assert }) => {
    await post(' ')
    assert.isEmpty(await Note.all())
  })

  test('refuses a form without the token', async ({ assert }) => {
    await fetch(`${url}/notes`, {
      method: 'POST',
      body: new URLSearchParams({ text: 'Note' }),
      redirect: 'manual',
    })
    assert.isEmpty(await Note.all())
  })
})
