import Note from '#models/note'
import { noteValidator } from '#validators/note'
import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import { readFileSync } from 'node:fs'
import { findPackageJSON } from 'node:module'

const { version } = JSON.parse(
  readFileSync(findPackageJSON('@adonisjs/core', import.meta.url)!, 'utf8')
) as { version: string }

export default class NotesController {
  async index({ view }: HttpContext) {
    return view.render('pages/home', {
      version,
      node: process.versions.node,
      database: db.primaryConnectionName === 'pg' ? 'PostgreSQL' : 'SQLite',
      notes: await Note.query().orderBy('id', 'desc').limit(20),
    })
  }

  async store({ request, response }: HttpContext) {
    await Note.create(await request.validateUsing(noteValidator))
    return response.redirect().toRoute('home')
  }
}
