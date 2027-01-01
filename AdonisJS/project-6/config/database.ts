import env from '#start/env'
import app from '@adonisjs/core/services/app'
import { defineConfig } from '@adonisjs/lucid'

const databaseUrl = env.get('DATABASE_URL')

const migrations = {
  naturalSort: true,
  paths: ['database/migrations'],
}

const dbConfig = defineConfig({
  /**
   * PostgreSQL, if .env has its address, otherwise SQLite. The tests empty
   * their database, so they never use the one of .env
   */
  connection: databaseUrl && !app.inTest ? 'pg' : 'sqlite',
  connections: {
    pg: {
      client: 'pg',
      connection: { connectionString: databaseUrl },
      migrations,
    },

    /**
     * A file in the directory tmp
     */
    sqlite: {
      client: 'better-sqlite3',
      connection: {
        filename: app.tmpPath(app.inTest ? 'test.sqlite3' : 'db.sqlite3'),
      },
      useNullAsDefault: true,
      migrations,
    },
  },
})

export default dbConfig
