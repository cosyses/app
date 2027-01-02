import Env from '@ioc:Adonis/Core/Env'
import Application from '@ioc:Adonis/Core/Application'
import type { DatabaseConfig } from '@ioc:Adonis/Lucid/Database'

const databaseUrl = Env.get('DATABASE_URL')
const inTest = Env.get('NODE_ENV') === 'test'

const databaseConfig: DatabaseConfig = {
  /**
   * PostgreSQL, if .env has its address, otherwise SQLite. The tests empty
   * their database, so they never use the one of .env
   */
  connection: databaseUrl && !inTest ? 'pg' : 'sqlite',

  connections: {
    pg: {
      client: 'pg',
      connection: databaseUrl,
      migrations: {
        naturalSort: true,
      },
      healthCheck: false,
    },

    /**
     * A file in the directory tmp
     */
    sqlite: {
      client: 'sqlite',
      connection: {
        filename: Application.tmpPath(inTest ? 'test.sqlite3' : 'db.sqlite3'),
      },
      migrations: {
        naturalSort: true,
      },
      useNullAsDefault: true,
      healthCheck: false,
    },
  },
}

export default databaseConfig
