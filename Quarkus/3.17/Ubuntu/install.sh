#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
quarkusVersion="3.17"
quarkusJavaVersions="17 21"
quarkusGeneratorVersion="3.17.8"
# Newer versions have another name for this setting
javaProjectChanges=("src/main/resources/application.properties s/hibernate-orm\.schema-management\.strategy/hibernate-orm.database.generation/")
# Its settings keep a backslash that newer versions remove, and only replace $
quarkusEscapes="dollar"
frameworkOutdated="Quarkus 3.17"
}

source "${cosysesPath}/Quarkus/install-base.sh"
