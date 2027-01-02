#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
micronautVersion="4.7"
micronautJavaVersion="17"
frameworkOutdated="Micronaut 4.7"
# The generator in the web only creates projects for its own version
micronautGeneratorVersion="4.7.6"
micronautGeneratorChecksum="06e2f2a130068aaef0cbe8ab1f2d2accd7f4daeb82e93927cfd42fef86d90350"
# The session it injects does not have all methods of Hibernate, the one behind it does
javaProjectChanges=(
  "src/main/java/app/NoteController.java s/= this\.session\$/= this.session.unwrap(Session.class)/"
  "src/main/kotlin/app/NoteController.kt s/= session\.doReturningWork/= session.unwrap(Session::class.java).doReturningWork/"
)
}

source "${cosysesPath}/Micronaut/install-base.sh"
