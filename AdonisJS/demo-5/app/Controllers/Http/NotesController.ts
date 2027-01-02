import Application from '@ioc:Adonis/Core/Application'
import type { HttpContextContract } from '@ioc:Adonis/Core/HttpContext'
import Database from '@ioc:Adonis/Lucid/Database'
import Note from 'App/Models/Note'
import NoteValidator from 'App/Validators/NoteValidator'

export default class NotesController {
  public async index({ view }: HttpContextContract) {
    return view.render('home', {
      version: Application.adonisVersion?.toString(),
      node: process.versions.node,
      database: Database.primaryConnectionName === 'pg' ? 'PostgreSQL' : 'SQLite',
      notes: await Note.query().orderBy('id', 'desc').limit(20),
    })
  }

  public async store({ request, response }: HttpContextContract) {
    const { text } = await request.validate(NoteValidator)
    await Note.create({ text: text.trim() })
    return response.redirect().toRoute('home')
  }
}
