#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project in any language with the command of its framework, or keeps the project the directory already has, then
installs its dependencies and builds it. The commands run as the user, with a home the user can write to. The project is
created in a temporary directory and copied over, so the directory may exist already and contain other files (e.g. a
mounted volume), which are kept. The language has to be installed. PHP projects use: cosyses Composer create-project.sh

Without an install command, the dependencies are installed by the project file:
  package.json      npm ci (npm install without package-lock.json)
  requirements.txt  pip install in the environment .venv, created with the newest Python installed
  go.mod            go mod download
  Cargo.toml        cargo fetch
  Gemfile           bundle install in vendor/bundle
  mix.exs           mix deps.get
Other project files (pom.xml, build.gradle.kts, *.csproj, ...) resolve the dependencies in their build command.

OPTIONS:
  --help            Show this message
  --appPath         Directory of the project
  --projectFile     File that shows that the project exists, relative to its directory, e.g. package.json
  --createCommand   Command that creates the project in the directory "project" of the current directory, only needed
                    if the project does not exist
  --installCommand  Command that installs the dependencies in the project, "-" for none, default: by the project file
  --buildCommand    Command that builds the project, default: none
  --profileFile     Script to source before the commands, e.g. /etc/profile.d/dotnet.sh, default: none
  --user            System user who owns the project and runs the commands, default: www-data

Example: ${scriptFileName} --appPath /var/www/app --projectFile package.json --createCommand "npm create --yes vite@latest project -- --template react-ts" --buildCommand "npm run build"
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

appPath=
projectFile=
createCommand=
installCommand=
buildCommand=
profileFile=
user=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${appPath}" ]]; then
  >&2 echo "No app path specified!"
  usage
  exit 1
fi

if [[ -z "${projectFile}" ]]; then
  >&2 echo "No project file specified!"
  usage
  exit 1
fi

if [[ -z "${user}" ]]; then
  user="www-data"
fi

if ! id "${user}" > /dev/null 2>&1; then
  >&2 echo "User: ${user} does not exist!"
  exit 1
fi

if [[ -n "${profileFile}" ]] && [[ ! -f "${profileFile}" ]]; then
  >&2 echo "Profile file not found: ${profileFile}"
  exit 1
fi

if [[ -z "${installCommand}" ]]; then
  case "${projectFile}" in
    package.json)
      installCommand="if [[ -f package-lock.json ]]; then npm ci; else npm install; fi"
      ;;
    requirements.txt)
      # The newest of the installed versions, python3 may be the older one of the distribution
      pythonCommand=$(compgen -c python3. | grep -E '^python3\.[0-9]+$' | sort -Vu | tail -n 1 || true)
      installCommand="if [[ ! -x .venv/bin/python ]]; then ${pythonCommand:-python3} -m venv .venv; fi; .venv/bin/python -m pip install --disable-pip-version-check -r requirements.txt"
      ;;
    go.mod)
      installCommand="go mod download"
      ;;
    Cargo.toml)
      installCommand="cargo fetch"
      ;;
    Gemfile)
      installCommand="bundle config set --local path vendor/bundle && bundle install"
      ;;
    mix.exs)
      installCommand="mix local.hex --force --if-missing && mix local.rebar --force --if-missing && mix deps.get"
      ;;
  esac
elif [[ "${installCommand}" == "-" ]]; then
  installCommand=
fi

source "${cosysesPath}/Cosyses/user-home.sh"

# Runs a command in a directory as the project user
runInPath()
{
  local path="${1}"
  local command="${2}"
  local script
  script="set -e; cd $(printf '%q' "${path}")"
  if [[ -n "${profileFile}" ]]; then
    script+="; source $(printf '%q' "${profileFile}")"
  fi
  # On its own line, so that a list of commands stops at the first failure
  script+=$'\n'"${command}"
  if [[ "${user}" != "$(whoami)" ]]; then
    runuser -u "${user}" -- env HOME="${userHome}" LANG="${LANG:-C.UTF-8}" bash -c "${script}" 2>&1
  else
    env HOME="${userHome}" LANG="${LANG:-C.UTF-8}" bash -c "${script}" 2>&1
  fi
}

if [[ ! -d "${appPath}" ]]; then
  echo "Creating app path: ${appPath}"
  mkdir -p "${appPath}"
  chown "${user}": "${appPath}"
fi

if [[ -f "${appPath}/${projectFile}" ]]; then
  echo "Project already exists in: ${appPath}"
else
  if [[ -z "${createCommand}" ]]; then
    >&2 echo "No ${projectFile} found in: ${appPath} and no create command specified!"
    usage
    exit 1
  fi

  tmpPath=$(mktemp -d)
  chown "${user}": "${tmpPath}"

  echo "Creating project with: ${createCommand}"
  runInPath "${tmpPath}" "${createCommand}"

  if [[ ! -f "${tmpPath}/project/${projectFile}" ]]; then
    >&2 echo "The create command wrote no project/${projectFile}!"
    exit 1
  fi

  # Files the directory already has (e.g. a README.md) are not replaced by those of the framework
  while IFS= read -r -d '' file; do
    relativeFile="${file#"${tmpPath}/project/"}"
    if [[ -e "${appPath}/${relativeFile}" ]] || [[ -L "${appPath}/${relativeFile}" ]]; then
      echo "Keeping existing file: ${relativeFile}"
      rm -f "${file}"
    fi
  done < <(find "${tmpPath}/project" ! -type d -print0)

  echo "Copying project to: ${appPath}"
  # The entries are copied one by one: copying "project/." would also set the times of the directory itself, which fails
  # if it belongs to another user (e.g. a mounted volume)
  find "${tmpPath}/project" -mindepth 1 -maxdepth 1 -exec cp -a {} "${appPath}/" \;
  rm -rf "${tmpPath}"
fi

if [[ -n "${installCommand}" ]]; then
  echo "Installing dependencies in: ${appPath}"
  runInPath "${appPath}" "${installCommand}"
fi

if [[ -n "${buildCommand}" ]]; then
  echo "Building project with: ${buildCommand}"
  runInPath "${appPath}" "${buildCommand}"
fi
