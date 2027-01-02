#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="VertX"
javaFrameworkVersion="17"
javaFrameworkRelease="4.3.8"
frameworkName="vertx"
frameworkTitle="Vert.x"
frameworkPort="8888"
# It passes the result of blocking code on in another way
javaProjectChanges=(
  "src/main/java/app/App.java s/vertx\(\)\.executeBlocking\(\(\) -> notes\.add\(text\)\)/vertx().<Boolean>executeBlocking(promise -> promise.complete(notes.add(text)))/; s/vertx\(\)\.executeBlocking\(\(\) -> (NotesPage\.render\(.*\))\)$/vertx().<String>executeBlocking(promise -> promise.complete(\1))/"
)
}

source "${cosysesPath}/Java/web/install-base.sh"
