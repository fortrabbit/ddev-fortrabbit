#!/usr/bin/env bats

# Run in the add-on root: bats ./tests/test.bats
# Needs bats-core, bats-assert, bats-file and bats-support.
# The tests use a fake frbit (tests/testdata/bin/frbit), so they need no fortrabbit account.

setup() {
  set -eu -o pipefail

  export GITHUB_REPO=fortrabbit/ddev-fortrabbit

  TEST_BREW_PREFIX="$(brew --prefix 2>/dev/null || true)"
  export BATS_LIB_PATH="${BATS_LIB_PATH}:${TEST_BREW_PREFIX}/lib:/usr/lib/bats"
  bats_load_library bats-assert
  bats_load_library bats-file
  bats_load_library bats-support

  export DIR="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." >/dev/null 2>&1 && pwd)"
  export PROJNAME="test-$(basename "${GITHUB_REPO}")"
  mkdir -p "${HOME}/tmp"
  export TESTDIR="$(mktemp -d "${HOME}/tmp/${PROJNAME}.XXXXXX")"
  export DDEV_NONINTERACTIVE=true
  export DDEV_NO_INSTRUMENTATION=true
  export CI=true

  export PATH="${DIR}/tests/testdata/bin:${PATH}"
  export FAKE_FRBIT_LOG="${TESTDIR}/frbit.log"
  export FAKE_FRBIT_LINKED=1
  export FAKE_FRBIT_PUSHED_DB="${TESTDIR}/pushed.sql"
  : >"${FAKE_FRBIT_LOG}"

  ddev delete -Oy "${PROJNAME}" >/dev/null 2>&1 || true
  cd "${TESTDIR}"
  mkdir -p web
  run ddev config --project-name="${PROJNAME}" --project-tld=ddev.site --project-type=php --docroot=web --upload-dirs=uploads,../storage/app/public
  assert_success
  run ddev start -y
  assert_success
}

teardown() {
  set -eu -o pipefail
  ddev delete -Oy "${PROJNAME}" >/dev/null 2>&1
  if [ -n "${GITHUB_ENV:-}" ]; then
    [ -e "${GITHUB_ENV:-}" ] && echo "TESTDIR=${HOME}/tmp/${PROJNAME}" >> "${GITHUB_ENV}"
  else
    [ "${TESTDIR}" != "" ] && rm -rf "${TESTDIR}"
  fi
}

# Push refuses MariaDB, DDEV's default.
use_mysql() {
  run ddev delete -Oy "${PROJNAME}"
  assert_success
  run ddev config --database=mysql:8.4
  assert_success
  run ddev start -y
  assert_success
}

install_addon() {
  run ddev add-on get "${DIR}"
  assert_success
  assert_file_exists .ddev/providers/fortrabbit.yaml
  refute_output --partial "no upload_dirs"
}

@test "pull imports the database and every upload folder" {
  set -eu -o pipefail
  install_addon

  run ddev pull fortrabbit -y
  assert_success

  run ddev mysql -N -e "SELECT id FROM fortrabbit_pulled"
  assert_success
  assert_output "42"

  assert_file_exists web/uploads/pulled.txt
  assert_file_exists storage/app/public/pulled.txt

  run cat "${FAKE_FRBIT_LOG}"
  assert_line "frbit link --json"
  assert_line "frbit db pull --output .ddev/.downloads/db.sql.gz --force"
  assert_line "frbit files pull -- web/uploads"
  assert_line "frbit files pull -- storage/app/public"
}

@test "pull passes each upload folder to frbit as one argument" {
  set -eu -o pipefail
  run ddev config --docroot="" --upload-dirs="my files,--confirm=en-test11"
  assert_success
  run ddev restart -y
  assert_success
  install_addon

  run ddev pull fortrabbit -y --skip-db
  assert_success

  run cat "${FAKE_FRBIT_LOG}"
  assert_line "frbit files pull -- my files"
  assert_line "frbit files pull -- --confirm=en-test11"
}

@test "pull without upload_dirs copies the database only" {
  set -eu -o pipefail
  run ddev config --upload-dirs=""
  assert_success
  run ddev restart -y
  assert_success
  run ddev add-on get "${DIR}"
  assert_success
  assert_output --partial "This project has no upload_dirs"

  run ddev pull fortrabbit -y
  assert_success
  assert_output --partial "no upload_dirs set, so no files were pulled"

  run grep -c "files pull" "${FAKE_FRBIT_LOG}"
  assert_output "0"
}

@test "pull names the upload folder that is missing on the environment" {
  set -eu -o pipefail
  install_addon
  export FAKE_FRBIT_MISSING=web/uploads

  run ddev pull fortrabbit -y
  assert_failure
  assert_output --partial "copying web/uploads failed"
}

@test "pull stops before the dump when nothing is linked" {
  set -eu -o pipefail
  install_addon
  export FAKE_FRBIT_LINKED=0

  run ddev pull fortrabbit -y
  assert_failure
  assert_output --partial "frbit link <env-id>"

  run grep -c "db pull" "${FAKE_FRBIT_LOG}"
  assert_output "0"
}

@test "push sends the database and every upload folder" {
  set -eu -o pipefail
  install_addon
  use_mysql
  run ddev mysql -e "CREATE TABLE local_only (id INT); INSERT INTO local_only VALUES (7);"
  assert_success

  run ddev push fortrabbit -y --environment=FORTRABBIT_CONFIRM=en-test11
  assert_success

  run grep -A1 "INSERT INTO .local_only." "${FAKE_FRBIT_PUSHED_DB}"
  assert_success
  assert_output --partial "(7)"

  run cat "${FAKE_FRBIT_LOG}"
  assert_line "frbit db push .ddev/.downloads/db.sql.gz en-test11 --confirm en-test11"
  assert_line "frbit files push -e en-test11 --confirm en-test11 -- web/uploads"
  assert_line "frbit files push -e en-test11 --confirm en-test11 -- storage/app/public"
}

@test "push without upload_dirs sends the database only" {
  set -eu -o pipefail
  run ddev config --upload-dirs=""
  assert_success
  run ddev restart -y
  assert_success
  run ddev add-on get "${DIR}"
  assert_success
  use_mysql

  run ddev push fortrabbit -y --environment=FORTRABBIT_CONFIRM=en-test11
  assert_success
  assert_output --partial "no upload_dirs set, so no files were pushed"

  run grep -c "files push" "${FAKE_FRBIT_LOG}"
  assert_output "0"
  run grep -c "db push" "${FAKE_FRBIT_LOG}"
  assert_output "1"
}

@test "push names the upload folder that fails on the environment" {
  set -eu -o pipefail
  install_addon
  export FAKE_FRBIT_MISSING=storage/app/public

  run ddev push fortrabbit -y --skip-db --environment=FORTRABBIT_CONFIRM=en-test11
  assert_failure
  assert_output --partial "copying storage/app/public to en-test11 failed, see the message above"
}

@test "push stops when nothing is linked" {
  set -eu -o pipefail
  install_addon
  export FAKE_FRBIT_LINKED=0

  run ddev push fortrabbit -y --environment=FORTRABBIT_CONFIRM=en-test11
  assert_failure
  assert_output --partial "fortrabbit: frbit could not resolve the environment"

  run grep -c "push" "${FAKE_FRBIT_LOG}"
  assert_output "0"
}

@test "push without a terminal needs FORTRABBIT_CONFIRM, for the database and for the files" {
  set -eu -o pipefail
  install_addon
  use_mysql

  run ddev push fortrabbit -y
  assert_failure
  assert_output --partial "database push requires interactive confirmation"

  run ddev push fortrabbit -y --skip-db
  assert_failure
  assert_output --partial "files push requires interactive confirmation"

  run grep -c -- "--confirm" "${FAKE_FRBIT_LOG}"
  assert_output "0"
}

@test "push refuses a FORTRABBIT_CONFIRM for another environment" {
  set -eu -o pipefail
  install_addon
  use_mysql

  run ddev push fortrabbit -y --environment=FORTRABBIT_ENVIRONMENT=en-other1,FORTRABBIT_CONFIRM=en-test11
  assert_failure
  assert_output --partial "--confirm must exactly match en-other1"

  run test -s "${FAKE_FRBIT_PUSHED_DB}"
  assert_failure
}

@test "push refuses MariaDB before replacing anything" {
  set -eu -o pipefail
  install_addon

  run ddev push fortrabbit -y --skip-files --environment=FORTRABBIT_CONFIRM=en-test11
  assert_failure
  assert_output --partial "pushing the database needs MySQL in DDEV"

  run grep -c "db push" "${FAKE_FRBIT_LOG}"
  assert_output "0"
}

# bats test_tags=release
@test "install from release" {
  set -eu -o pipefail
  run ddev add-on get "${GITHUB_REPO}"
  assert_success
  assert_file_exists .ddev/providers/fortrabbit.yaml
}
