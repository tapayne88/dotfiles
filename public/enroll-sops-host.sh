#!/bin/sh
################################################################################
# enroll-sops-host.sh
#
# Enrolls THIS machine into the fleet's sops-encrypted secrets. Run it on a
# freshly installed host, after the first rebuild that includes the sops
# module: that rebuild auto-generates /var/lib/sops-nix/key.txt (via
# sops.age.generateKey) and logs an expected decryption failure, because no
# secret is wrapped for this machine's new key yet.
#
#   1. reads this host's auto-generated age public key (read-only)
#   2. appends it to .sops.yaml after the host-keys anchor comment
#   3. fetches the recovery key from 1Password (or $SOPS_RECOVERY_FILE)
#   4. runs `sops updatekeys` on every file in the secrets dir
#      (re-wrap only: secret values are not touched)
#   5. prints the commit + rebuild steps to finish
#
# Safe to re-run: an already-enrolled key is a no-op.
################################################################################

set -e

# --- Fleet configuration (set once when the fleet is created) -----------------
OP_RECOVERY_REF="op://Personal/sops-recovery/key"  # 1Password item holding the recovery age key
SECRETS_DIR="nixos/modules/features/secrets"      # repo-relative; all sops files live here

# --- Environment overrides -----------------------------------------------------
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/git/dotfiles}" # matches hostSettings.dotfilesDir

# --- Internals ------------------------------------------------------------------
AGE_KEY_FILE="/var/lib/sops-nix/key.txt"
SOPS_YAML="$DOTFILES_DIR/.sops.yaml"
ANCHOR="enroll-sops-host.sh appends host keys below this line"
TMP_RECOVERY=""

cleanup() { [ -n "$TMP_RECOVERY" ] && rm -f "$TMP_RECOVERY"; }
trap cleanup EXIT
die() { echo "enroll-sops-host.sh: $*" >&2; exit 1; }

command -v nix >/dev/null || die "nix not found"
[ -f "$SOPS_YAML" ] || die "$SOPS_YAML not found — run from the dotfiles checkout, or set DOTFILES_DIR"
[ -f "$AGE_KEY_FILE" ] || die "$AGE_KEY_FILE missing — rebuild with the sops module first (it generates the key)"

# 1. This host's public key. age-keygen -y only prints the public half of an
#    existing key file; nothing is created or modified here.
PUBKEY="$(sudo nix shell nixpkgs#age -c age-keygen -y "$AGE_KEY_FILE")"
echo "==> This host's sops identity: $PUBKEY"

# 2. Add it to .sops.yaml after the anchor, unless already present. The new
#    entry inherits the anchor line's indentation, so .sops.yaml reformatting
#    won't break it.
if grep -q "$PUBKEY" "$SOPS_YAML"; then
  echo "==> Already listed in .sops.yaml"
else
  grep -q "$ANCHOR" "$SOPS_YAML" || die "anchor comment not found in .sops.yaml — add '$ANCHOR' inside the age: recipient list, or insert '$PUBKEY' by hand"
  awk -v anchor="$ANCHOR" -v key="$PUBKEY" '
    { print }
    index($0, anchor) { indent = $0; sub(/[^ ].*$/, "", indent); print indent "- " key }
  ' "$SOPS_YAML" > "$SOPS_YAML.tmp" && mv "$SOPS_YAML.tmp" "$SOPS_YAML"
  echo "==> Added to .sops.yaml"
fi

# 3. Recovery key: 1Password CLI, or a manually exported file (fresh installs
#    before `op` is authenticated can set SOPS_RECOVERY_FILE instead).
if [ -n "$SOPS_RECOVERY_FILE" ]; then
  RECOVERY_FILE="$SOPS_RECOVERY_FILE"
elif command -v op >/dev/null; then
  TMP_RECOVERY="$(mktemp /dev/shm/sops-recovery.XXXXXX)"
  op read "$OP_RECOVERY_REF" > "$TMP_RECOVERY" || die "op read failed — unlock 1Password / check $OP_RECOVERY_REF, or export SOPS_RECOVERY_FILE=<key file>"
  RECOVERY_FILE="$TMP_RECOVERY"
else
  die "1Password CLI not available — export SOPS_RECOVERY_FILE=<downloaded recovery key file>"
fi

# 4. Re-wrap every encrypted secret so this host gets its own stanza.
#    sops shows the recipient diff and asks you to confirm each file.
SECRETS="$(find "$DOTFILES_DIR/$SECRETS_DIR" -type f)"
[ -n "$SECRETS" ] || die "no secret files found in $SECRETS_DIR"
for SECRET in $SECRETS; do
  echo "==> updatekeys: $SECRET"
  SOPS_AGE_KEY_FILE="$RECOVERY_FILE" nix shell nixpkgs#sops -c sops updatekeys "$SECRET"
done

echo ""
echo "Enrollment complete. To finish:"
echo "  cd $DOTFILES_DIR"
echo "  git add .sops.yaml $SECRETS_DIR && git commit -m 'sops: enroll $(hostname)'"
echo "  nh os switch    # or your usual rebuild"
echo "Then verify:  systemctl status sops-nix && cat /run/secrets/ha-mcp-token"
