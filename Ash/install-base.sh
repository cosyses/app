#!/bin/bash -e

# Creates a Phoenix project with the Ash Framework, everything else is done by the script of Phoenix

# Set by the version specific install.sh which sources this script:
#   ashVersion    e.g. 3.43
# and for an older version, because the installer only knows exact versions and "this one or a newer one":
#   ashRelease    exact version new projects start with, e.g. 3.4.74, later updates stay in its line
#   ashPhoenixVersion, ashPostgresVersion, ashSqliteVersion  versions of its packages that work with it, e.g. 2.1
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
  # The packages ask whether they may replace an exact version of Ash with any version 3, also with --yes
  local answers="< /dev/null"
  if [[ -n "${ashRelease}" ]]; then
    answers="<<< \$'n\nn\nn\nn'"
  fi
  local package="ash_postgres${ashPostgresVersion:+@${ashPostgresVersion}}"
  if [[ "${1}" == "sqlite3" ]]; then
    package="ash_sqlite${ashSqliteVersion:+@${ashSqliteVersion}}"
  fi
  if [[ -n "${ashRelease}" ]]; then
    # The installer first selects the newest libraries for Phoenix, and keeps them. Ash 3.4 needs an older one of these
    printf '%s' "sed -i '/defp deps do/{n;s/\$/\n      {:decimal, \"~> 2.0\"},/}' mix.exs && grep -qF '{:decimal, ' mix.exs && "
  fi
  printf '%s' "mix local.rebar --force --if-missing && mix archive.install hex igniter_new --force" \
    " && mix igniter.install ash@${ashRelease:-${ashVersion}} ash_phoenix${ashPhoenixVersion:+@${ashPhoenixVersion}} ${package} --yes ${answers}"
  if [[ -n "${ashRelease}" ]]; then
    printf '%s' " && sed -i 's/{:ash, \"== ${ashRelease}\"}/{:ash, \"~> ${ashRelease}\"}/' mix.exs && grep -qF '{:ash, \"~> ${ashRelease}\"}' mix.exs" \
      " && sed -i '/{:decimal, /d' mix.exs"
  fi
  # The package of an older version does not ask for it
  if [[ "${1}" == "sqlite3" ]] && [[ -z "${ashSqliteVersion}" ]]; then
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
