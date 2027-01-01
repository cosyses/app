#!/bin/bash -e

# Adapts a project the generator of AdonisJS just created, called by install-base.sh as the project user:
#   prepare-project.sh <directory of the project> <demo: yes or no>

adonisPath=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "${1}"
demo="${2}"

# replace <file> <expression of sed> <text the file has to contain afterwards>
replace()
{
  sed -i "${2}" "${1}"
  if ! grep -qF "${3}" "${1}"; then
    >&2 echo "The generator of AdonisJS wrote an unexpected ${1}, without: ${3}"
    exit 1
  fi
}

# Installed again in the final directory, with the versions of the routine
rm -rf node_modules package-lock.json

# PostgreSQL in addition to SQLite
cp "${adonisPath}/project/config/database.ts" config/database.ts
replace start/env.ts "s,^\( *\)DB_DATABASE: .*,&\n\1DATABASE_URL: Env.schema.string.optional()\,," "DATABASE_URL:"

# Browsers do not send these cookies to an address without HTTPS, all forms would be refused there
for file in config/app.ts config/session.ts; do
  replace "${file}" "s,secure: app.inProduction\,,secure: app.inProduction \&\& env.get('APP_URL').startsWith('https://')\,," "startsWith('https://')"
done

# The tests start a server of their own, next to the running one
printf '\nHOST=127.0.0.1\nPORT=3334\n' >> .env.test

if [[ "${demo}" == "yes" ]]; then
  cp -r "${adonisPath}/demo/." .
  # Not in #generated/controllers yet, the development server and the build write that file
  replace start/routes.ts "s,^router.on('/').render('pages/home').as('home')$,const NotesController = () => import('#controllers/notes_controller')\n\nrouter.get('/'\, [NotesController\, 'index']).as('home')\nrouter.post('/notes'\, [NotesController\, 'store']).as('notes.store')," "NotesController, 'store'"
fi
