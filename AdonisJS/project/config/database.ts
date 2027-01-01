import env from '#start/env'
import app from '@adonisjs/core/services/app'
import { defineConfig } from '@adonisjs/lucid'

const databaseUrl = env.get('DATABASE_URL')

const migrations = {
  naturalSort: true,
  paths: ['database/migrations'],
}

const schemaGeneration = {
  enabled: true,
  rulesPaths: ['./database/schema_rules.js'],
}

const dbConfig = defineConfig({
  /**
   * PostgreSQL, if .env has its address, otherwise SQLite. The tests empty
   * their database, so they never use the one of .env
   */
  connection: databaseUrl && !app.inTest ? 'pg' : 'sqlite',

  /**
   * Pretty-print SQL debug output in development logs.
   */
  prettyPrintDebugQueries: true,

  connections: {
    pg: {
      client: 'pg',
      connection: { connectionString: databaseUrl },
      migrations,
      schemaGeneration,
      debug: app.inDev,
    },

    /**
     * A file in the directory tmp
     */
    sqlite: {
      client: 'better-sqlite3',
      connection: {
        filename: app.tmpPath(env.get('DB_DATABASE')),
      },
      useNullAsDefault: true,
      migrations,
      schemaGeneration,
      debug: app.inDev,
    },
  },
})

export default dbConfig
