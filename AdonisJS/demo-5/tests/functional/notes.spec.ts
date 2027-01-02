import Database from '@ioc:Adonis/Lucid/Database'
import TestUtils from '@ioc:Adonis/Core/TestUtils'
import { test } from '@japa/runner'
import Note from 'App/Models/Note'

test.group('Notes', (group) => {
  group.setup(() => TestUtils.db().migrate())
  group.each.setup(async () => {
    await Database.beginGlobalTransaction()
    return () => Database.rollbackGlobalTransaction()
  })

  test('adds a note', async ({ client }) => {
    const answer = await client.post('/notes').form({ text: 'First <note>' }).withCsrfToken().redirects(0)
    answer.assertStatus(302)
    const page = await client.get('/')
    page.assertTextIncludes('First &lt;note&gt;')
  })

  test('refuses an empty note', async ({ client, assert }) => {
    await client.post('/notes').form({ text: ' ' }).withCsrfToken().redirects(0)
    assert.isEmpty(await Note.all())
  })

  test('refuses a form without the token', async ({ client, assert }) => {
    await client.post('/notes').form({ text: 'Note' }).redirects(0)
    assert.isEmpty(await Note.all())
  })
})
