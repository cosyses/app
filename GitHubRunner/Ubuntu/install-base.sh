#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs a self-hosted GitHub Actions runner from the archive of the GitHub release into its own directory and, with
a registration token, registers it at the repository (or organisation) and runs it: with systemd as a service of
the runner user, otherwise (in a container) with start and stop scripts. Without a token it is only installed. A
runner that is already registered in the directory is left alone; it updates itself.

The registration token comes from the repository's Settings > Actions > Runners > New self-hosted runner, or from the
API: POST /repos/<owner>/<repo>/actions/runners/registration-token (valid for one hour).

OPTIONS:
  --help      Show this message
  --url       URL of the repository or organisation, e.g. https://github.com/owner/repo
  --token     Registration token (optional, without it the runner is only installed)
  --name      Name of the runner, default: the host name
  --labels    Comma separated extra labels (optional)
  --userName  User the runner runs as, created if missing, default: github-runner
  --path      Directory of the runner, default: /opt/actions-runner
  --docker    Add the user to the group docker, so jobs can use Docker (yes/no), default: yes if the group exists
              (members of the group docker are effectively root, only use this for trusted repositories)

Example: ${scriptFileName} --url https://github.com/owner/repo --token AAAA... --labels web02 --path /opt/actions-runner/owner-repo
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${runnerVersion}" ]] || [[ -z "${runnerChecksumX64}" ]] || [[ -z "${runnerChecksumArm64}" ]]; then
  >&2 echo "No runner version and checksums specified!"
  echo ""
  exit 1
fi

url=
token=
name=
labels=
userName=
path=
docker=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -n "${token}" ]] && [[ -z "${url}" ]]; then
  >&2 echo "No URL specified for the token!"
  usage
  exit 1
fi

if [[ -z "${name}" ]]; then
  name=$(hostname)
fi

if [[ -z "${userName}" ]]; then
  userName="github-runner"
fi

if [[ -z "${path}" ]]; then
  path="/opt/actions-runner"
fi

if [[ -z "${docker}" ]]; then
  if getent group docker >/dev/null; then
    docker="yes"
  else
    docker="no"
  fi
fi

if [[ "${docker}" != "yes" ]] && [[ "${docker}" != "no" ]]; then
  >&2 echo "Invalid value for docker: ${docker}, use yes or no"
  exit 1
fi

case "$(dpkg --print-architecture)" in
  amd64) runnerArchitecture="x64"; runnerChecksum="${runnerChecksumX64}";;
  arm64) runnerArchitecture="arm64"; runnerChecksum="${runnerChecksumArm64}";;
  *) >&2 echo "Unsupported architecture: $(dpkg --print-architecture)"; exit 1;;
esac

install-package ca-certificates
install-package wget
install-package sudo

ensure-user -u "${userName}"
if [[ "${docker}" == "yes" ]]; then
  echo "Adding user: ${userName} to group: docker"
  usermod -a -G docker "${userName}"
fi

mkdir -p "${path}"
chown "${userName}": "${path}"

if [[ -f "${path}/.runner" ]]; then
  echo "Runner in: ${path} is already registered, leaving it alone"
else
  runnerArchive="actions-runner-linux-${runnerArchitecture}-${runnerVersion}.tar.gz"
  runnerDownloadUrl="https://github.com/actions/runner/releases/download/v${runnerVersion}/${runnerArchive}"
  runnerDownloadPath=$(mktemp -d)

  echo "Downloading GitHub Actions runner ${runnerVersion} from: ${runnerDownloadUrl}"
  wget -nv "${runnerDownloadUrl}" -O "${runnerDownloadPath}/${runnerArchive}" 2>&1

  echo "Verifying checksum of: ${runnerArchive}"
  echo "${runnerChecksum}  ${runnerDownloadPath}/${runnerArchive}" | sha256sum --check --strict

  echo "Extracting runner to: ${path}"
  tar -xzf "${runnerDownloadPath}/${runnerArchive}" -C "${path}"
  chown -R "${userName}": "${path}"
  rm -rf "${runnerDownloadPath}"

  echo "Installing dependencies of the runner"
  "${path}/bin/installdependencies.sh"

  if [[ -n "${token}" ]]; then
    echo "Registering runner: ${name} at: ${url}"
    runnerConfigParameters=( --unattended --replace --url "${url}" --token "${token}" --name "${name}" )
    if [[ -n "${labels}" ]]; then
      runnerConfigParameters+=( --labels "${labels}" )
    fi
    run-as-user "${userName}" "cd \"${path}\" && ./config.sh" "${runnerConfigParameters[@]}"
  fi
fi

if [[ ! -f "${path}/.runner" ]]; then
  echo "Runner is not registered, run this script with --url and --token to register and start it"
  exit 0
fi

# systemd when it runs (a server), otherwise start and stop scripts (a container)
if [[ -d /run/systemd/system ]]; then
  if [[ ! -f "${path}/.service" ]]; then
    echo "Installing runner service"
    (cd "${path}" && ./svc.sh install "${userName}")
  fi
  runnerServiceName=$(cat "${path}/.service")
  echo "Starting runner service: ${runnerServiceName}"
  systemctl enable "${runnerServiceName}"
  systemctl start "${runnerServiceName}"
  systemctl --no-pager status "${runnerServiceName}"
else
  runnerStartName="github-runner-$(basename "${path}")"

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/20-${runnerStartName}.sh"
    cat <<EOF > "/usr/local/lib/start/20-${runnerStartName}.sh"
#!/usr/bin/env bash
echo "Starting GitHub Actions runner in: ${path}"
cd "${path}"
nohup sudo -H -u "${userName}" ./run.sh >>"${path}/runner.log" 2>&1 &
echo "\$!" > "/var/run/${runnerStartName}.pid"
EOF
    chmod +x "/usr/local/lib/start/20-${runnerStartName}.sh"
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/20-${runnerStartName}.sh"
    cat <<EOF > "/usr/local/lib/stop/20-${runnerStartName}.sh"
#!/usr/bin/env bash
echo "Stopping GitHub Actions runner in: ${path}"
pkill -15 -u "${userName}" -f "${path}/bin/Runner.Listener" || true
rm -f "/var/run/${runnerStartName}.pid"
EOF
    chmod +x "/usr/local/lib/stop/20-${runnerStartName}.sh"
  fi
fi
