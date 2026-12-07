[![add-on registry](https://img.shields.io/badge/DDEV-Add--on_Registry-blue)](https://addons.ddev.com)
[![tests](https://github.com/fortrabbit/ddev-fortrabbit/actions/workflows/tests.yml/badge.svg?branch=main)](https://github.com/fortrabbit/ddev-fortrabbit/actions/workflows/tests.yml?query=branch%3Amain)
[![release](https://img.shields.io/github/v/release/fortrabbit/ddev-fortrabbit)](https://github.com/fortrabbit/ddev-fortrabbit/releases/latest)

# DDEV fortrabbit

`ddev pull fortrabbit` for PHP apps hosted on [fortrabbit](https://www.fortrabbit.com): it copies the database and the upload folders of a fortrabbit environment into a local [DDEV](https://ddev.com) project. Nothing is written to fortrabbit. For Craft CMS projects, it takes the place of Craft Copy.

> [!WARNING]
> **Experimental.** This add-on is new and changes without notice. Try it on a copy of your project first, and tell us what breaks in the [issues](https://github.com/fortrabbit/ddev-fortrabbit/issues).

## The three steps of a pull

`ddev pull fortrabbit` runs three steps on your computer, each with the [frbit CLI](https://docs.fortrabbit.com/platform/automation/cli):

1. Checks that frbit is installed and signed in, and finds the environment: the one linked with `frbit link`, or the one deploying the current branch of a connected repository.
2. Dumps the environment's database with `frbit db pull` and imports it into DDEV, replacing the local database.
3. Copies every folder listed in DDEV's `upload_dirs` with `frbit files pull`, rsync over SSH. Changed files are overwritten; local files are never deleted.

The pull skips the code, which comes from Git. The add-on works the same for Craft CMS, Laravel, WordPress or any other PHP app. It ships no CLI of its own and stores no credentials. frbit uses its own sign-in and your SSH key.

## Requirements

- DDEV 1.25.1 or later
- frbit 1.16 or later, signed in, with your SSH key on your fortrabbit account
- MySQL or MariaDB in DDEV; PostgreSQL is not supported

## Setup

1. Install the frbit CLI and sign in: `frbit auth login`. Without a system keychain, for example on headless Linux, set a personal API token as `FRBIT_TOKEN` instead.
2. Add your SSH key to your fortrabbit account, if it is not there yet: `frbit ssh-keys add`.
3. In the project root, link the environment: `frbit link <env-id>`. A repository connected to a fortrabbit app needs no link: the environment deploying the current branch is used.
4. Tell DDEV where the uploads live, relative to the docroot, then restart. In Craft CMS you define these folders yourself, in the filesystems of your volumes, so only you know them. List every one; without them, only the database is pulled:

   ```sh
   ddev config --upload-dirs=../storage/app/public    # Craft CMS 6 public disk, outside the docroot
   ddev config --upload-dirs=assets,files             # several folders inside the docroot
   ddev restart
   ```

5. Install the add-on and commit the `.ddev` folder:

   ```sh
   ddev add-on get fortrabbit/ddev-fortrabbit
   ```

## Usage

| Command | What it does |
| --- | --- |
| `ddev pull fortrabbit` | Replace the local database with the environment's, and copy the upload folders |
| `ddev pull fortrabbit --skip-files` | Database only |
| `ddev pull fortrabbit --skip-db` | Upload folders only |

Another environment than the linked one: `ddev pull fortrabbit --environment=FORTRABBIT_ENVIRONMENT=en-xxxxxx`.

## Good to know

- Pull overwrites changed local files but never deletes local files that are gone on the environment.
- fortrabbit runs MySQL, DDEV defaults to MariaDB. To match production, use `ddev config --database=mysql:8.4`.
- On Windows, copying files needs WSL2, as DDEV recommends anyway. Without WSL2, use `ddev pull fortrabbit --skip-files`.
- On an environment created a few minutes ago, SSH can drop once. Run the pull again.
- Pushing to fortrabbit is not part of this add-on yet. Use `frbit db push` and `frbit files push`.
- To keep your own changes to `.ddev/providers/fortrabbit.yaml`, delete its first line (`#ddev-generated`). Otherwise `ddev add-on get` replaces the file.

## Credits

Maintained by [fortrabbit](https://github.com/fortrabbit).
