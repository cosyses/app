#!/bin/bash -e

scriptName="${0##*/}"

usage()
{
cat >&2 << EOF

usage: ${scriptName} options

Creates a database and a login that owns it (as user in the role db_owner) on a SQL Server, logged in as the
administrator sa with sqlcmd (installed with: cosyses SQLServer <version>).

OPTIONS:
  --help              Show this message
  --databaseHost      Database host, default: 127.0.0.1
  --databasePort      Database port, default: 1433
  --saPassword        Password of the administrator sa
  --databaseName      Database to create
  --databaseUser      Login to create, owner of the database
  --databasePassword  Password of the login
  --keepExisting      Keep an existing login and database instead of failing (yes/no), default: no

Example: ${scriptName} --saPassword Secret.Pass1 --databaseName fleet --databaseUser fleet --databasePassword Fleet.Pass1 --keepExisting yes
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

databaseHost=
databasePort=
saPassword=
databaseName=
databaseUser=
databasePassword=
keepExisting=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${databaseHost}" ]]; then
  databaseHost="127.0.0.1"
fi

if [[ -z "${databasePort}" ]]; then
  databasePort="1433"
fi

if [[ -z "${saPassword}" ]]; then
  >&2 echo "No sa password specified!"
  usage
  exit 1
fi

if [[ -z "${databaseName}" ]]; then
  >&2 echo "No database name specified!"
  usage
  exit 1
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

if [[ -z "${keepExisting}" ]]; then
  keepExisting="no"
fi

if ! command -v sqlcmd >/dev/null; then
  >&2 echo "sqlcmd not found, install it with: cosyses SQLServer <version>"
  exit 1
fi

# sqlcmd variables are replaced as text: names go in brackets, values in N'', with ] and ' doubled
quoteName()
{
  echo "[${1//]/]]}]"
}

quoteValue()
{
  echo "N'${1//\'/\'\'}'"
}

sqlAdmin()
{
  SQLCMDPASSWORD="${saPassword}" sqlcmd -C -S "${databaseHost},${databasePort}" -U sa -b -h -1 -W "$@"
}

loginExists=$(sqlAdmin -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.server_principals WHERE name = $(quoteValue "${databaseUser}")")
if [[ "${loginExists}" == "1" ]]; then
  if [[ "${keepExisting}" != "yes" ]]; then
    >&2 echo "Login already exists: ${databaseUser}"
    exit 1
  fi
  echo "Keeping existing login: ${databaseUser}"
else
  echo "Creating login: ${databaseUser}"
  sqlAdmin -Q "CREATE LOGIN $(quoteName "${databaseUser}") WITH PASSWORD = $(quoteValue "${databasePassword}"), CHECK_POLICY = OFF"
fi

databaseExists=$(sqlAdmin -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = $(quoteValue "${databaseName}")")
if [[ "${databaseExists}" == "1" ]]; then
  if [[ "${keepExisting}" != "yes" ]]; then
    >&2 echo "Database already exists: ${databaseName}"
    exit 1
  fi
  echo "Keeping existing database: ${databaseName}"
else
  echo "Creating database: ${databaseName}"
  sqlAdmin -Q "CREATE DATABASE $(quoteName "${databaseName}")"
fi

echo "Granting db_owner on database: ${databaseName} to: ${databaseUser}"
sqlAdmin -d "${databaseName}" -Q "IF USER_ID($(quoteValue "${databaseUser}")) IS NULL CREATE USER $(quoteName "${databaseUser}") FOR LOGIN $(quoteName "${databaseUser}"); ALTER ROLE db_owner ADD MEMBER $(quoteName "${databaseUser}");"
