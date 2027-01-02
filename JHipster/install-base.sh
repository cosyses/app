#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an application with JHipster (Spring Boot with Maven, a client with Angular, React or Vue.js, accounts with JWT)
in a directory, or takes over the JHipster application with Maven the directory already has. Writes its settings to
config/application.properties, builds it and runs it as a service with this file as additional configuration. Java and
Node.js have to be installed (cosyses Java 25, cosyses Node.js 26.13), for the development mode also Watchexec (cosyses
Watchexec 2.10).

JHipster creates the accounts admin and user, whose passwords are the same as their names. A new application only gets one
admin account instead, if an admin user and password are specified. The production mode requires them for a new one.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the application
  --user              System user who owns the application and runs it, default: the owner of the directory, www-data if
                      it is root or the directory does not exist
  --mode              production (builds the jar and runs it, needs PostgreSQL) or development (builds client and server
                      again after changes), default: production
  --hostName          Host name of the application, for the links in its mails, default: localhost
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new application in development uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: jhipster
  --databaseUser      Database user, default: jhipster
  --databasePassword  Database password
  --adminUser         Login of the admin of a new application, in lower case
  --adminPassword     Password of the admin of a new application, 4 to 72 characters
  --clientFramework   Framework of the client of a new application: angular, react or vue, default: angular
  --demo              Create a new application with notes as an example of an entity (yes/no), default: no
  --serviceName       Name of the service, default: jhipster, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/jhipster --databaseHost localhost --databasePassword secret --adminUser admin --adminPassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${jhipsterVersion}" ]] || [[ -z "${jhipsterJavaVersion}" ]] || [[ -z "${jhipsterNodeVersion}" ]]; then
  >&2 echo "No version of JHipster, Java and Node.js specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
adminUser=
adminPassword=
clientFramework=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="jhipster"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${jhipsterJavaVersion}"
requireNode "${jhipsterNodeVersion}"
if [[ "${mode}" == "development" ]] && [[ ! -x "$(command -v watchexec)" ]]; then
  >&2 echo "The development mode needs Watchexec, install it first (cosyses Watchexec 2.10)"
  exit 1
fi

if [[ -z "${clientFramework}" ]]; then
  clientFramework="angular"
fi
if [[ ! "${clientFramework}" =~ ^(angular|react|vue)$ ]]; then
  >&2 echo "Invalid value for client framework: ${clientFramework}, use angular, react or vue"
  exit 1
fi

accountsFile="${appPath}/src/main/resources/config/liquibase/data/user.csv"
newApplication="no"
createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  newApplication="yes"
  if [[ "${mode}" == "production" ]] && [[ -z "${databaseHost}" ]]; then
    >&2 echo "JHipster uses PostgreSQL in production, specify the database host!"
    exit 1
  fi
  if [[ "${mode}" == "production" ]] && [[ -z "${adminUser}" ]]; then
    >&2 echo "A new application in production needs an admin user and password, because JHipster's own accounts are public!"
    exit 1
  fi
  if [[ -n "${adminUser}" ]] && [[ ! "${adminUser}" =~ ^[a-z0-9_.@-]{1,50}$ ]]; then
    >&2 echo "Invalid admin user: ${adminUser}, use lower case letters, digits and _.@-"
    exit 1
  fi
  # bcrypt ignores everything behind 72 bytes
  passwordLength=$(printf '%s' "${adminPassword}" | wc -c)
  if [[ -n "${adminUser}" ]] && { [[ "${passwordLength}" -lt 4 ]] || [[ "${passwordLength}" -gt 72 ]]; }; then
    >&2 echo "The admin password needs 4 to 72 characters!"
    exit 1
  fi

  # Older versions of the generator start Git, although the project gets no repository
  if [[ "${jhipsterNeedsGit}" == "yes" ]] && [[ ! -x "$(command -v git)" ]]; then
    install-package git
  fi

  settings="s/clientFramework .*/clientFramework ${clientFramework}/"
  if [[ -n "${databaseHost}" ]]; then
    settings+="; s/devDatabaseType .*/devDatabaseType postgresql/"
  fi
  createCommand="mkdir project && cd project"
  createCommand+=" && sed $(printf '%q' "${settings}") $(printf '%q' "${cosysesPath}/JHipster/project/app.jdl") > app.jdl"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && cat $(printf '%q' "${cosysesPath}/JHipster/demo/note.jdl") >> app.jdl"
  fi
  createCommand+=" && ${jhipsterAsks:+CI=true }npx --yes 'generator-jhipster@~${jhipsterVersion}.0' jdl app.jdl --skip-fake-data --skip-install --skip-git --force"
  if [[ "${jhipsterFixesVueWatch}" == "yes" ]] && [[ "${clientFramework}" == "vue" ]]; then
    # Without the two dashes npm takes the option --watch itself, and the client is not built again after changes
    createCommand+=" && sed -i '/webapp:build:dev/s/\"npm run vite-build\"/\"npm run vite-build --\"/' package.json && grep -qF '\"npm run vite-build --\"' package.json"
  fi
  createCommand+=" && printf '\n/config/application.properties\n/data/\n/.server/\n' >> .gitignore"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile pom.xml \
  --createCommand "${createCommand}" \
  --installCommand "if [[ -f package-lock.json ]]; then npm ci; else npm install; fi" \
  --user "${user}"

# Prints the bcrypt hash of the admin password
passwordHash()
{
  PASSWORD="${adminPassword}" perl -e '
    open(my $random, "<:raw", "/dev/urandom") or die; read($random, my $bytes, 21);
    my @characters = (".", "/", "A" .. "Z", "a" .. "z", "0" .. "9");
    my $salt = join("", map { $characters[ord($_) % 64] } split(//, $bytes)) . ".";
    my $hash = crypt($ENV{PASSWORD}, "\$2b\$10\$" . $salt);
    die "bcrypt is not available\n" unless defined $hash && $hash =~ /^\$2b\$10\$.{53}$/;
    # The name of the same algorithm in the accounts of JHipster
    print "\$2a" . substr($hash, 3);'
}

# The accounts are loaded into the database with the first start, and must not change afterwards
if [[ "${newApplication}" == "yes" ]] && [[ -n "${adminUser}" ]]; then
  echo "Setting admin account: ${adminUser}"
  hash=$(passwordHash)
  {
    head -n 1 "${accountsFile}"
    echo "1;${adminUser};${hash};Administrator;Administrator;${adminUser%%@*}@localhost;;true;en;system;system"
  } > "${accountsFile}.new"
  cat "${accountsFile}.new" > "${accountsFile}"
  rm -f "${accountsFile}.new"
  rolesFile="$(dirname "${accountsFile}")/user_authority.csv"
  sed -i '/^2;/d' "${rolesFile}"
elif grep -qsF '$2a$10$gSAhZrxMllrbgj/kkK9UceBPpChGWJA7SYIb1Mqo.n5aNLq1/oRrC' "${accountsFile}"; then
  >&2 echo "Warning: The application creates the account admin with the public password of JHipster, change it after the first start!"
fi

# Spring Boot reads this file in the working directory, its values replace those in src/main/resources
createPropertiesFile
setEnvValue server.port "${port}"
setEnvValue spring.docker.compose.enabled "false"
setEnvValue jhipster.mail.base-url "http://${hostName:-localhost}"
# In development JHipster opens the console of H2 without a login, and H2 itself on another port for all addresses
if ! hasEnvValue spring.h2.console.enabled; then
  setEnvValue spring.h2.console.enabled "false"
fi
if ! hasEnvValue jhipster.security.authentication.jwt.base64-secret; then
  setEnvValue jhipster.security.authentication.jwt.base64-secret "$(head -c 64 /dev/urandom | base64 -w 0)"
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue spring.datasource.url "$(jdbcUrl)"
  setEnvValue spring.datasource.username "$(springValue "${databaseUser}")"
  setEnvValue spring.datasource.password "$(springValue "${databasePassword}")"
elif [[ "${newApplication}" == "yes" ]]; then
  # Not in the directory target, which a build may empty
  setEnvValue spring.datasource.url "jdbc:h2:file:./data/app;DB_CLOSE_DELAY=-1"
fi

waitForDatabase

# The client is built with the installed Node.js, otherwise Maven downloads another one
skipClient=( -Dskip.installnodenpm -Dskip.npm )
if [[ "${mode}" == "production" ]]; then
  echo "Building client"
  runMaven -Pprod clean
  runInApp npm run webapp:prod
  echo "Building server"
  runMaven -Pprod -DskipTests "${skipClient[@]}" package

  jarFile=$(find "${appPath}/target" -maxdepth 1 -name "*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" | head -n 1)
  if [[ -z "${jarFile}" ]]; then
    >&2 echo "The build wrote no jar file to: ${appPath}/target"
    exit 1
  fi
  # The running application keeps its file, until it is started again with the new one
  runInApp mkdir -p .server
  runInApp mv -f "${jarFile}" ".server/app.jar"
  serviceCommand="exec java -jar .server/app.jar"
else
  # Downloads the dependencies now, so the service starts quickly and a project that does not compile is noticed here
  echo "Compiling server"
  runMaven "${skipClient[@]}" test-compile
  # build-watch starts the server and builds the client after changes. The server starts again when its classes change
  compileCommand="./mvnw --batch-mode --no-transfer-progress --quiet ${skipClient[*]} compile"
  serviceCommand="export MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}");"
  serviceCommand+=" watchexec --postpone --watch src/main/java --watch src/main/resources --shell bash -- $(printf '%q' "${compileCommand}") &"
  serviceCommand+=" exec npm run build-watch"
fi

createService "${serviceCommand}" \
  --description "${serviceName} (JHipster)" \
  --writtenBy "cosyses JHipster"
