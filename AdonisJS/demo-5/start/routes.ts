import Route from '@ioc:Adonis/Core/Route'

Route.get('/', 'NotesController.index').as('home')
Route.post('/notes', 'NotesController.store').as('notes.store')
