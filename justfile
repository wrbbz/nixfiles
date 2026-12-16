propagate := if os() == "linux" { "doas" } else { "sudo" }

[private]
default:
  @just --list

# exconnect (VPN-only) is updated only when reachable, otherwise kept as locked.
# Updates flake, commits lock file and builds the new revision (wo push)
update:
  #!/usr/bin/env bash
  set -euo pipefail
  {{ if os() == "macos" { "ulimit -n 4096" } else { "" } }}

  # Stash only if there is something to stash, and restore it however we exit
  if ! git diff --quiet || ! git diff --cached --quiet; then
    git stash push
    trap 'git stash pop' EXIT
  fi
  git pull

  inputs=$(jq -r '.nodes.root.inputs | keys[] | select(. != "exconnect")' flake.lock)
  if timeout 15 git ls-remote "$(jq -r '.nodes.exconnect.original.url' flake.lock)" HEAD >/dev/null 2>&1; then
    inputs+=$'\nexconnect'
  else
    echo "exconnect is unreachable, keeping its locked revision" >&2
  fi

  # The flake refuses to build a dirty tree, so the lock is committed before the build
  export NIX_CONFIG=$'access-tokens = github.com='"$(gh auth token)"$'\ncommit-lock-file-summary = reference-update(flake): updates lock file'
  nh {{ if os() == "macos" { "darwin" } else { "os" } }} build --commit-lock-file $(printf -- '-U %s ' $inputs) .

  # Fetch every locked input (including ones the build didn't need) so the
  # nil LSP doesn't prompt "Some flake inputs are not available" in nvim
  nix flake archive >/dev/null || echo "nix flake archive failed; nil may prompt to fetch inputs" >&2

# Builds current revision of NixOs
[linux]
build:
  nh os build .

# Builds current revision of nix-darwin
[macos]
build:
  nh darwin build .

# Switches to the built NixOs revision
[linux]
switch:
  nh os switch .

# Switches to the built nix-darwin revision
[macos]
switch:
  nh darwin switch .

# Edit an encrypted secrets file in $EDITOR (sops handles decrypt/re-encrypt)
# Argument: filename inside secrets/ (with or without path prefix / .yaml extension)
# Examples: just edit-secrets git  |  just edit-secrets secrets/git.yaml
edit-secrets file:
  #!/usr/bin/env bash
  set -euo pipefail
  path="{{file}}"
  path="${path#secrets/}"   # strip leading secrets/ if present
  path="${path%.yaml}"      # strip .yaml if present
  sops "secrets/${path}.yaml"

reencrypt file:
  #!/usr/bin/env bash
  set -euo pipefail
  path="{{file}}"
  path="${path#secrets/}"   # strip leading secrets/ if present
  path="${path%.yaml}"      # strip .yaml if present
  sops updatekeys "secrets/${path}.yaml"

# Garbage collect all unused nix store entries
[linux]
gc:
  # garbage collect all unused nix store entries(system-wide)
  {{ propagate }} nix-collect-garbage --delete-older-than 7d
  # garbage collect all unused nix store entries(for the user - home-manager)
  # https://github.com/NixOS/nix/issues/8508
  nix-collect-garbage --delete-older-than 7d

[macos]
gc:
  nh clean all
