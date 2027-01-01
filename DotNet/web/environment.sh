#!/bin/bash -e

# Writes the settings all .NET applications share to .env: environment, host names and connection strings. Sourced by
# the routines (e.g. DotNet/web/install-base.sh) after Cosyses/framework.sh

# Quotes a value of a connection string
connectionValue()
{
  printf '"%s"' "${1//\"/\"\"}"
}

createEnvFile
if [[ "${mode}" == "production" ]]; then
  setEnvValue ASPNETCORE_ENVIRONMENT Production
else
  setEnvValue ASPNETCORE_ENVIRONMENT Development
fi
setEnvValue AllowedHosts "$(printf '%q' "${hostName//,/;};localhost;127.0.0.1")"
if [[ -n "${databaseHost}" ]]; then
  connectionString="Host=${databaseHost};Port=${databasePort};Database=$(connectionValue "${databaseName}")"
  connectionString+=";Username=$(connectionValue "${databaseUser}");Password=$(connectionValue "${databasePassword}")"
  setEnvValue ConnectionStrings__PostgreSQL "$(printf '%q' "${connectionString}")"
elif ! hasEnvValue ConnectionStrings__SQLite; then
  setEnvValue ConnectionStrings__SQLite "$(printf '%q' "Data Source=${appPath}/app.db")"
fi
