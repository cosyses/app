#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an ASP.NET Core project (C#) in a directory, or takes over the project the directory already has
(one *.csproj file). Writes its settings to .env, builds it and runs it as a service. The .NET SDK has to be installed
(cosyses DotNet ${aspNetCoreVersion}).

The variables in .env are exported to the application (the file is read by bash) and replace the values in
appsettings.json: ASPNETCORE_ENVIRONMENT, ASPNETCORE_HTTP_PORTS, AllowedHosts and with a database host
ConnectionStrings__PostgreSQL.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --template          Kind of a new project: webapp (Razor Pages), mvc, blazor (rendered on the server) or webapi (Minimal
                      APIs), default: webapp
  --mode              production (publishes to bin/publish and runs it) or development (dotnet watch, applies changes),
                      default: production
  --hostName          Comma separated host names of the application, localhost is always added, default: localhost
  --port              HTTP port, default: 5000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: aspnetcore
  --databaseUser      Database user, default: aspnetcore
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: aspnetcore, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/aspnetcore --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${aspNetCoreVersion}" ]]; then
  >&2 echo "No ASP.NET Core version specified!"
  echo ""
  exit 1
fi

appPath=
user=
template=
mode=
hostName=
port=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="aspnetcore"
frameworkPort="5000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${template}" ]]; then
  template="webapp"
fi

if [[ ! "${template}" =~ ^(webapp|mvc|blazor|webapi)$ ]]; then
  >&2 echo "Invalid template: ${template}, use webapp, mvc, blazor or webapi"
  exit 1
fi

if ! dotnet --list-sdks 2>/dev/null | grep -q "^${aspNetCoreVersion//./\\.}\."; then
  >&2 echo "ASP.NET Core ${aspNetCoreVersion} needs the .NET SDK ${aspNetCoreVersion}, install it first (cosyses DotNet ${aspNetCoreVersion})"
  exit 1
fi

export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1

projectFiles=()
if [[ -d "${appPath}" ]]; then
  readarray -t projectFiles < <(find "${appPath}" -maxdepth 1 -name "*.csproj" -printf '%f\n')
fi
if [[ "${#projectFiles[@]}" -gt 1 ]]; then
  >&2 echo "More than one project file found in: ${appPath}"
  exit 1
fi
# The root component of a Blazor project is called App already
projectName="App"
if [[ "${template}" == "blazor" ]]; then
  projectName="Web"
fi
projectFile="${projectFiles[0]:-${projectName}.csproj}"

# Without HTTPS in the application, the server in front of it takes care of that
createCommand="dotnet new ${template} --name ${projectName} --output project --framework net${aspNetCoreVersion} --no-https --no-restore"
createCommand+=" && cp $(printf '%q' "${cosysesPath}/AspNetCore/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/AspNetCore/demo/common")/. $(printf '%q' "${cosysesPath}/AspNetCore/demo/${template}")/. project/"
  createCommand+=" && dotnet add project/${projectName}.csproj package Microsoft.EntityFrameworkCore.Sqlite --version '${aspNetCoreVersion}.*'"
  createCommand+=" && dotnet add project/${projectName}.csproj package Npgsql.EntityFrameworkCore.PostgreSQL --version '${aspNetCoreVersion}.*'"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile "${projectFile}" \
  --createCommand "${createCommand}" \
  --installCommand "dotnet restore $(printf '%q' "${projectFile}")" \
  --user "${user}"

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
setEnvValue ASPNETCORE_HTTP_PORTS "${port}"
setEnvValue AllowedHosts "$(printf '%q' "${hostName//,/;};localhost;127.0.0.1")"
if [[ -n "${databaseHost}" ]]; then
  connectionString="Host=${databaseHost};Port=${databasePort};Database=$(connectionValue "${databaseName}")"
  connectionString+=";Username=$(connectionValue "${databaseUser}");Password=$(connectionValue "${databasePassword}")"
  setEnvValue ConnectionStrings__PostgreSQL "$(printf '%q' "${connectionString}")"
elif ! hasEnvValue ConnectionStrings__SQLite; then
  setEnvValue ConnectionStrings__SQLite "$(printf '%q' "Data Source=${appPath}/app.db")"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp dotnet publish "${projectFile}" --configuration Release --output bin/publish --disable-build-servers
  assemblyName=$(runInApp dotnet msbuild "${projectFile}" -getProperty:AssemblyName | tail -n 1)
  serviceCommand="cd bin/publish && exec dotnet $(printf '%q' "${assemblyName}.dll")"
else
  serviceCommand="exec dotnet watch --non-interactive --project $(printf '%q' "${projectFile}") run --no-launch-profile"
fi

createService "export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1; ${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (ASP.NET Core)" \
  --writtenBy "cosyses AspNetCore"
