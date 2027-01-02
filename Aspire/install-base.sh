#!/bin/bash -e

# Creates and runs an application with Aspire. Sourced by the version specific install.sh (e.g.
# Aspire/17.0/Ubuntu/install.sh), which sets aspireVersion and aspireDotNetVersion (of a new project) before, and
# aspireCli="no" for versions before the Aspire CLI, which get the files in project-<version>/, too

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a solution (C#) with Aspire in a directory, or takes over the one the directory already has, writes its settings
to .env, builds it and runs it as a service. A new solution has three projects: AppHost (describes the parts of the
application and how they belong together), Web (ASP.NET Core) and ServiceDefaults (telemetry and health checks). The
.NET SDK has to be installed (cosyses DotNet ${aspireDotNetVersion})$(if [[ "${aspireCli}" == "no" ]]; then echo "."; else echo ", for the mode development also the Aspire CLI"; echo "(cosyses AspireCLI ${aspireVersion})."; fi)

The AppHost is made for development: there it starts the projects and the dashboard with their logs and telemetry. In
production the web project is published and runs on its own.

The variables in .env are exported to the application (the file is read by bash) and replace the values in
appsettings.json: ASPNETCORE_ENVIRONMENT, ASPNETCORE_HTTP_PORTS, AllowedHosts and with a database host
ConnectionStrings__PostgreSQL. With AppHost__BrowserToken the dashboard keeps its login token, otherwise every start
writes a new one to the log of the service.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the solution
  --appHostFile       Project file of the AppHost in it, default: AppHost/AppHost.csproj
  --projectFile       Project file of the web project that runs in production, default: Web/Web.csproj
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (publishes the web project to bin/publish and runs it) or development (runs the AppHost
                      with the dashboard, applies changes), default: production
  --hostName          Comma separated host names of the application, localhost is always added, default: localhost
  --port              HTTP port, default: 5000
  --dashboardPort     Port of the dashboard in development, only reachable from the computer itself, the two ports after
                      it receive telemetry. An AppHost with a launchSettings.json uses the ports in there instead,
                      default: 18888
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: aspire
  --databaseUser      Database user, default: aspire
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: aspire, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/aspire --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${aspireVersion}" ]] || [[ -z "${aspireDotNetVersion}" ]]; then
  >&2 echo "No Aspire and .NET version specified!"
  echo ""
  exit 1
fi

appPath=
appHostFile=
projectFile=
user=
mode=
hostName=
port=
dashboardPort=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="aspire"
frameworkPort="5000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${appHostFile}" ]]; then
  appHostFile="AppHost/AppHost.csproj"
fi

if [[ -z "${projectFile}" ]]; then
  projectFile="Web/Web.csproj"
fi

if [[ -z "${dashboardPort}" ]]; then
  dashboardPort="18888"
fi

if [[ ! "${dashboardPort}" =~ ^[0-9]+$ ]]; then
  >&2 echo "Invalid port of the dashboard: ${dashboardPort}"
  exit 1
fi

if ! dotnet --list-sdks 2>/dev/null | grep -q "^${aspireDotNetVersion//./\\.}\."; then
  >&2 echo "Aspire needs the .NET SDK ${aspireDotNetVersion}, install it first (cosyses DotNet ${aspireDotNetVersion})"
  exit 1
fi

if [[ "${mode}" == "development" ]] && [[ "${aspireCli}" != "no" ]] && [[ ! -x "$(command -v aspire)" ]]; then
  >&2 echo "The mode development needs the Aspire CLI, install it first (cosyses AspireCLI ${aspireVersion})"
  exit 1
fi

export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1

framework="--framework net${aspireDotNetVersion}"
createCommand="dotnet new install 'Aspire.ProjectTemplates@${aspireVersion}.*'"
createCommand+=" && dotnet new sln --name App --output project"
createCommand+=" && dotnet new aspire-apphost --name AppHost --output project/AppHost ${framework}"
createCommand+=" && dotnet new aspire-servicedefaults --name ServiceDefaults --output project/ServiceDefaults ${framework}"
createCommand+=" && dotnet new web --name Web --output project/Web ${framework} --no-https --no-restore"
# Its random ports would replace those of this routine
createCommand+=" && rm -r project/AppHost/Properties"
if [[ "${aspireCli}" != "no" ]]; then
  createCommand+=" project/AppHost/aspire.config.json"
fi
createCommand+=" && cp $(printf '%q' "${cosysesPath}/DotNet/web/project/.gitignore") project/"
createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Aspire/project")/. project/"
if [[ "${aspireCli}" == "no" ]]; then
  createCommand+=" && rm project/aspire.config.json project/AppHost/AppHost.cs"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Aspire/project-${aspireVersion}")/. project/"
fi
createCommand+=" && dotnet add project/Web/Web.csproj reference project/ServiceDefaults/ServiceDefaults.csproj"
# dotnet watch only applies changes to projects the AppHost refers to
createCommand+=" && dotnet add project/AppHost/AppHost.csproj reference project/Web/Web.csproj"
if [[ "${aspireVersion}" == "17.0" ]]; then
  # Aspire 17.0.2 asks for 18.1.0, which has a known vulnerability (CVE-2026-142212)
  createCommand+=" && dotnet add project/AppHost/AppHost.csproj package YamlDotNet --version '18.1.*'"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/DotNet/web/demo")/. project/Web/"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/DotNet/web/demo-page/Page.cs") project/Web/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Aspire/demo")/. project/"
  createCommand+=" && dotnet add project/Web/Web.csproj package Microsoft.EntityFrameworkCore.Sqlite --version '${aspireDotNetVersion}.*'"
  createCommand+=" && dotnet add project/Web/Web.csproj package Aspire.Npgsql.EntityFrameworkCore.PostgreSQL --version '${aspireVersion}.*'"
fi
createCommand+=" && dotnet sln project add project/AppHost project/ServiceDefaults project/Web"

if [[ "${mode}" == "production" ]]; then
  restoreFile="${projectFile}"
else
  restoreFile="${appHostFile}"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile "${appHostFile}" \
  --createCommand "${createCommand}" \
  --installCommand "dotnet restore $(printf '%q' "${restoreFile}")" \
  --user "${user}"

source "${cosysesPath}/DotNet/web/environment.sh"
setEnvValue ASPNETCORE_HTTP_PORTS "${port}"

waitForDatabase

serviceCommand="export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1"
if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp dotnet publish "${projectFile}" --configuration Release --output bin/publish --disable-build-servers
  assemblyName=$(runInApp dotnet msbuild "${projectFile}" -getProperty:AssemblyName | tail -n 1)
  serviceCommand+="; cd bin/publish && exec dotnet $(printf '%q' "${assemblyName}.dll")"
else
  # The addresses of the AppHost are those of the dashboard
  serviceCommand+=" ASPIRE_CLI_TELEMETRY_OPTOUT=true DOTNET_ENVIRONMENT=Development ASPIRE_ALLOW_UNSECURED_TRANSPORT=true"
  serviceCommand+=" ASPNETCORE_URLS=http://localhost:${dashboardPort}"
  variablePrefix="ASPIRE"
  if [[ "${aspireCli}" == "no" ]]; then
    variablePrefix="DOTNET"
  fi
  serviceCommand+=" ${variablePrefix}_DASHBOARD_OTLP_ENDPOINT_URL=http://localhost:$((dashboardPort + 1))"
  serviceCommand+=" ${variablePrefix}_RESOURCE_SERVICE_ENDPOINT_URL=http://localhost:$((dashboardPort + 2))"
  if [[ "${aspireCli}" == "no" ]]; then
    serviceCommand+="; exec dotnet watch --non-interactive --project $(printf '%q' "${appHostFile}") run --no-launch-profile"
  else
    serviceCommand+="; exec aspire run --apphost $(printf '%q' "${appHostFile}") --non-interactive --nologo"
  fi
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Aspire)" \
  --writtenBy "cosyses Aspire"
