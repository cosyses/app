#!/bin/bash -e

scriptName="${0##*/}"

usage()
{
cat >&2 << EOF

usage: ${scriptName} options

Creates a login role and, if asked, a database owned by it, on the local server as the operating system user
postgres. Run it where the server runs.

OPTIONS:
  --help                   Show this message
  --databasePort           Database port, default: 5432
  --databaseUser           Name of the database user to create
  --databasePassword       Database password of the user to create
  --databaseName           Database to create, owned by the user (required if createInitialDatabase)
  --createInitialDatabase  Create the database, default: no
  --extensions             Extensions to create in the database, comma separated (e.g. vector,pg_trgm)
  --grantSuperRights       Make the user a superuser, default: no
  --keepExisting           Keep an existing user and database instead of failing (yes/no), default: no

Example: ${scriptName} --databaseUser user --databasePassword password --databaseName database --createInitialDatabase yes --extensions vector,pg_trgm
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

databasePort=
databaseUser=
databasePassword=
databaseName=
createInitialDatabase=
extensions=
grantSuperRights=
keepExisting=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${databasePort}" ]]; then
  databasePort=5432
fi

if [[ -z "${databaseUser}" ]]; then
  >&2 echo "No database user specified!"
  usage
  exit 1
fi

if [[ -z "${databasePassword}" ]]; then
  >&2 echo "No database password specified!"
  usage
  exit 1
fi

if [[ -z "${createInitialDatabase}" ]]; then
  createInitialDatabase="no"
fi

if [[ -z "${grantSuperRights}" ]]; then
  grantSuperRights="no"
fi

if [[ -z "${keepExisting}" ]]; then
  keepExisting="no"
fi

if { [[ "${createInitialDatabase}" == "yes" ]] || [[ -n "${extensions}" ]]; } && [[ -z "${databaseName}" ]]; then
  >&2 echo "No database name specified!"
  usage
  exit 1
fi

# psql as the server's administrator; names and values go in as psql variables, quoted by psql (:"name", :'value')
psqlAdmin()
{
  runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 -p "${databasePort}" "$@"
}

userExists=$(psqlAdmin -At -v user="${databaseUser}" <<'EOF'
SELECT count(*) FROM pg_roles WHERE rolname = :'user';
EOF
)

if [[ "${userExists}" == "1" ]]; then
  if [[ "${keepExisting}" != "yes" ]]; then
    >&2 echo "User already exists: ${databaseUser}"
    exit 1
  fi
  echo "Keeping existing user: ${databaseUser}"
else
  echo "Creating user: ${databaseUser}"
  psqlAdmin -v user="${databaseUser}" -v password="${databasePassword}" <<'EOF'
CREATE ROLE :"user" LOGIN PASSWORD :'password';
EOF
fi

if [[ "${grantSuperRights}" == "yes" ]]; then
  echo "Granting super rights to: ${databaseUser}"
  psqlAdmin -v user="${databaseUser}" <<'EOF'
ALTER ROLE :"user" SUPERUSER;
EOF
fi

if [[ "${createInitialDatabase}" == "yes" ]]; then
  databaseExists=$(psqlAdmin -At -v name="${databaseName}" <<'EOF'
SELECT count(*) FROM pg_database WHERE datname = :'name';
EOF
)
  if [[ "${databaseExists}" == "1" ]]; then
    if [[ "${keepExisting}" != "yes" ]]; then
      >&2 echo "Database already exists: ${databaseName}"
      exit 1
    fi
    echo "Keeping existing database: ${databaseName}"
  else
    echo "Creating database: ${databaseName}"
    psqlAdmin -v name="${databaseName}" -v user="${databaseUser}" <<'EOF'
CREATE DATABASE :"name" OWNER :"user" ENCODING 'UTF8' TEMPLATE template0;
EOF
  fi
fi

if [[ -n "${extensions}" ]]; then
  IFS=',' read -r -a extensionList <<< "${extensions}"
  for extension in "${extensionList[@]}"; do
    extension=$(echo "${extension}" | xargs)
    [[ -z "${extension}" ]] && continue
    echo "Creating extension: ${extension} in database: ${databaseName}"
    psqlAdmin -d "${databaseName}" -v extension="${extension}" <<'EOF'
CREATE EXTENSION IF NOT EXISTS :"extension";
EOF
  done
fi
