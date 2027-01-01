#!/bin/bash -e

# Creates and runs a web application with ASP.NET Core. Sourced by the version specific install.sh of a framework (e.g.
# Carter/11.0/Ubuntu/install.sh), which sets before:
#   dotNetFramework    name of the framework in texts, e.g. Carter
#   dotNetDirectory    its directory in Cosyses, e.g. Carter
#   dotNetVersion      .NET version of a new project, e.g. 11.0
#   dotNetTemplates    array, templates of dotnet new for a new project. The first one is the default, more than one can be
#                      chosen with --template
#   dotNetPackages     array, packages of a new project with their version, e.g. "Carter 11.0.*"
#   dotNetGrpc         yes: a second port for gRPC (HTTP/2)
#   dotNetPage         yes: the demo also gets DotNet/web/demo-page/Page.cs, always with the template webapi
#   dotNetDemoCommand  command that changes the demo in the directory project, after its files were copied
#   frameworkName      default name of the service, the database and its user, e.g. carter
# The directory of the framework has files of a new project in project/ (if it needs some) or, with the demo, those in
# demo/, or in demo/<template>/ if there is more than one template. The access to the database is in DotNet/web/demo.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project (C#) with ${dotNetFramework} in a directory, or takes over the project the directory already has
(one *.csproj file). Writes its settings to .env, builds it and runs it as a service. The .NET SDK has to be installed
(cosyses DotNet ${dotNetVersion}).

The variables in .env are exported to the application (the file is read by bash) and replace the values in
appsettings.json: ASPNETCORE_ENVIRONMENT, $(if [[ "${dotNetGrpc}" == "yes" ]]; then echo "Kestrel__Endpoints__*"; else echo "ASPNETCORE_HTTP_PORTS"; fi), AllowedHosts and with a database host
ConnectionStrings__PostgreSQL.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
$(if [[ "${#dotNetTemplates[@]}" -gt 1 ]]; then cat << EOT
  --template          Kind of a new project: webapp (Razor Pages), mvc, blazor (rendered on the server) or webapi (Minimal
                      APIs), default: ${dotNetTemplates[0]}
EOT
fi)
  --mode              production (publishes to bin/publish and runs it) or development (dotnet watch, applies changes),
                      default: production
  --hostName          Comma separated host names of the application, localhost is always added, default: localhost
  --port              HTTP port, default: 5000
$(if [[ "${dotNetGrpc}" == "yes" ]]; then echo "  --grpcPort          Port for gRPC (HTTP/2 without encryption), default: 5001"; fi)
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${dotNetFramework}" ]] || [[ -z "${dotNetDirectory}" ]] || [[ -z "${dotNetVersion}" ]] || [[ "${#dotNetTemplates[@]}" -eq 0 ]]; then
  >&2 echo "No framework, directory, .NET version and templates specified!"
  echo ""
  exit 1
fi

appPath=
user=
template=
mode=
hostName=
port=
grpcPort=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkPort="5000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${template}" ]]; then
  template="${dotNetTemplates[0]}"
fi

if [[ ! " ${dotNetTemplates[*]} " == *" ${template} "* ]]; then
  >&2 echo "Invalid template: ${template}, use one of: ${dotNetTemplates[*]}"
  exit 1
fi

if [[ -z "${grpcPort}" ]]; then
  grpcPort="5001"
fi

if [[ "${dotNetGrpc}" == "yes" ]] && { [[ ! "${grpcPort}" =~ ^[0-9]+$ ]] || [[ "${grpcPort}" == "${port}" ]]; }; then
  >&2 echo "Invalid port for gRPC: ${grpcPort}"
  exit 1
fi

if ! dotnet --list-sdks 2>/dev/null | grep -q "^${dotNetVersion//./\\.}\."; then
  >&2 echo "${dotNetFramework} needs the .NET SDK ${dotNetVersion}, install it first (cosyses DotNet ${dotNetVersion})"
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

# Without HTTPS in the application, the server in front of it takes care of that. The template grpc has no such option
createCommand="dotnet new ${template} --name ${projectName} --output project --framework net${dotNetVersion} --no-restore"
if [[ "${template}" != "grpc" ]]; then
  createCommand+=" --no-https"
fi
createCommand+=" && cp $(printf '%q' "${cosysesPath}/DotNet/web/project/.gitignore") project/"
if [[ "${demo}" != "yes" ]] && [[ -d "${cosysesPath}/${dotNetDirectory}/project" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${dotNetDirectory}/project")/. project/"
fi
for dotNetPackage in "${dotNetPackages[@]}"; do
  createCommand+=" && dotnet add project/${projectName}.csproj package ${dotNetPackage%% *} --version '${dotNetPackage#* }'"
done
if [[ "${demo}" == "yes" ]]; then
  demoPath="${cosysesPath}/${dotNetDirectory}/demo"
  if [[ "${#dotNetTemplates[@]}" -gt 1 ]]; then
    demoPath+="/${template}"
  fi
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/DotNet/web/demo")/. $(printf '%q' "${demoPath}")/. project/"
  if [[ "${dotNetPage}" == "yes" ]] || [[ "${template}" == "webapi" ]]; then
    createCommand+=" && cp $(printf '%q' "${cosysesPath}/DotNet/web/demo-page/Page.cs") project/"
  fi
  if [[ -n "${dotNetDemoCommand}" ]]; then
    createCommand+=" && (cd project && ${dotNetDemoCommand})"
  fi
  createCommand+=" && dotnet add project/${projectName}.csproj package Microsoft.EntityFrameworkCore.Sqlite --version '${dotNetVersion}.*'"
  createCommand+=" && dotnet add project/${projectName}.csproj package Npgsql.EntityFrameworkCore.PostgreSQL --version '${dotNetVersion}.*'"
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
if [[ "${dotNetGrpc}" == "yes" ]]; then
  # Without encryption a port is either for HTTP/1.1 (pages) or for HTTP/2 (gRPC)
  setEnvValue Kestrel__Endpoints__Http__Url "http://*:${port}"
  setEnvValue Kestrel__Endpoints__Http__Protocols Http1
  setEnvValue Kestrel__Endpoints__Grpc__Url "http://*:${grpcPort}"
  setEnvValue Kestrel__Endpoints__Grpc__Protocols Http2
else
  setEnvValue ASPNETCORE_HTTP_PORTS "${port}"
fi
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
  --description "${serviceName} (${dotNetFramework})" \
  --writtenBy "cosyses ${dotNetDirectory}"
