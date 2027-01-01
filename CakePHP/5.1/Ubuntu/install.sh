#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="5.1"
phpFrameworkPhpVersion="8.1"
# With PHP 8.5 its error handler reports the same warning without end
phpFrameworkNewestPhpVersion="8.4"
# The code style of its time, newer rules do not accept the files of the new project
cakePhpCodeSnifferVersion="5.1"
frameworkOutdated="CakePHP 5.1"
}

source "${cosysesPath}/CakePHP/install-base.sh"
