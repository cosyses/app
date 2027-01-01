#!/bin/bash -e

# Creates a Phoenix project with the Ash Framework, everything else is done by the script of Phoenix

# Set by the version specific install.sh which sources this script
if [[ -z "${ashVersion}" ]]; then
  >&2 echo "No version of Ash specified!"
  echo ""
  exit 1
fi

# Used by the sourced script
# shellcheck disable=SC2034
{
  phoenixFramework="Ash"
  frameworkName="ash"
  phoenixSetup="ashSetup"
  phoenixDemoSetup="ashDemoSetup"
}

# Ash's own installer adds the packages and adapts the files of Phoenix. Its build is removed, because it contains the
# path of the temporary directory the project is created in
ashSetup()
{
  local package="ash_postgres"
  if [[ "${1}" == "sqlite3" ]]; then
    package="ash_sqlite"
  fi
  printf '%s' "mix local.rebar --force --if-missing && mix archive.install hex igniter_new --force" \
    " && mix igniter.install ash@${ashVersion} ash_phoenix ${package} --yes < /dev/null"
  if [[ "${1}" == "sqlite3" ]]; then
    # Before the last line, the end of the module
    printf '%s' " && sed -i '\$ d' lib/app/repo.ex && cat $(printf '%q' "${cosysesPath}/Ash/project/repo-sqlite.ex") >> lib/app/repo.ex"
  fi
  if [[ "${demo}" != "yes" ]]; then
    printf '%s' " && rm -r _build"
  fi
}

ashDemoSetup()
{
  # Ash generates the migration for the table of the notes
  printf '%s' "rm priv/repo/migrations/20260101000000_create_notes.exs" \
    " && cp -r $(printf '%q' "${cosysesPath}/Ash/demo")/. ."
  if [[ "${1}" == "sqlite3" ]]; then
    printf '%s' " && sed -i 's/AshPostgres/AshSqlite/; s/postgres do/sqlite do/' lib/app/notes/note.ex"
  fi
  printf '%s' " && printf '\nconfig :app, ash_domains: [App.Notes]\n' >> config/config.exs" \
    " && mix ash.codegen create_notes && mix format && rm -r _build"
}

source "${cosysesPath}/Phoenix/install-base.sh"
