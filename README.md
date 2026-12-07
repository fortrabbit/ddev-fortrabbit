[![add-on registry](https://img.shields.io/badge/DDEV-Add--on_Registry-blue)](https://addons.ddev.com)
[![tests](https://github.com/fortrabbit/ddev-fortrabbit/actions/workflows/tests.yml/badge.svg?branch=main)](https://github.com/fortrabbit/ddev-fortrabbit/actions/workflows/tests.yml?query=branch%3Amain)
[![release](https://img.shields.io/github/v/release/fortrabbit/ddev-fortrabbit)](https://github.com/fortrabbit/ddev-fortrabbit/releases/latest)

# DDEV fortrabbit

Pull the database and the uploads of a [fortrabbit](https://www.fortrabbit.com) environment into a local [DDEV](https://ddev.com) project:

```sh
ddev pull fortrabbit
```

> [!WARNING]
> **Experimental.** This add-on is new and changes without notice. It only pulls: nothing is written to fortrabbit. Try it on a copy of your project first, and tell us what breaks in the [issues](https://github.com/fortrabbit/ddev-fortrabbit/issues).

The add-on calls the [frbit CLI](https://docs.fortrabbit.com/platform/automation/cli) on your computer, with its sign-in and your SSH key. It ships no CLI of its own.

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
