# self-hosted-helpers

Create initial ansible system user with simple password auth for new host provisioning in one simple and consistant command.  Your first real ansible run should remove remove or change the password set and add the correct ssh key to the known_hosts file

## Quick start

### Prerequisites

- `python3`
- `curl` (or `wget` — both are supported by the script, but wget is not
  installed by default on fresh Ubuntu 25.10+ or minimal systems)
- `bash`
- Root, or sudo — the playbook runs with `become: true`. When not already
  root, the script passes `--ask-become-pass` to prompt for the sudo password.

Run the following on a fresh host:

```bash
curl -fsSL https://raw.githubusercontent.com/MattyO/self-hosted-helpers/main/enable-ssh.sh | bash
```

This is the same command shown in the comment at the top of `enable-ssh.sh`.

## General architecture

The script (`enable-ssh.sh`) is the one-line entrypoint:

1. Checks that `python3` is available.
2. Downloads `enable-ssh.yml` from the configured base URL (`curl`, or `wget`
   as a fallback).
3. Creates a temporary virtualenv and installs `ansible-core` into it.
4. Runs the playbook locally against localhost (`-i localhost, -c local`).

The script works in a temporary directory (`/tmp/enable-ssh.XXXXXX`) which is
cleaned up on exit; nothing is left behind. It prompts for a new password for
the `ansible` user (twice, with confirmation).

The playbook (`enable-ssh.yml`) is intentionally narrow — it does **not**
configure public-key auth or harden sshd. It:

1. **Safety check** — refuses to run against anything but a single host
   (e.g. `-i localhost, -c local`).
2. **Installs and enables SSH** (`openssh-server`; service `ssh` on Debian,
   `sshd` elsewhere).
3. **Creates the `ansible` user** (unlocks it if it already exists) and sets
   the prompted password (stored as a `sha512` hash).
4. **Adds passwordless sudo** for the `ansible` user via
   `/etc/sudoers.d/90-ansible` (mode `0440`, validated with `visudo -cf`).

After it completes, run the **main playbook** to add the authorized SSH key
and disable password access.

## Environment variables

| Variable              | Default                                                                   | Description                              |
| --------------------- | ------------------------------------------------------------------------- | ---------------------------------------- |
| `ENABLE_SSH_BASE_URL` | `https://raw.githubusercontent.com/MattyO/self-hosted-helpers/main`       | Where the playbook is downloaded from.   |

## Extra arguments

Arguments passed to the script are forwarded straight to `ansible-playbook`:

```bash
./enable-ssh.sh -v --list-tasks
```
