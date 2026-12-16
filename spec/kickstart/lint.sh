#!/bin/bash
#
# Lint the EL kickstarts.
#
# Usage: lint.sh [KSVALIDATOR]
#
# - Validates each .cfg file with pykickstart's ksvalidator, for its EL
#   version, after replacing the #PLACEHOLDERS# (a '#' starts a comment).
# - Checks that each .cfg file uses only the known placeholders, has one
#   `url` for its EL version, and runs repodetect.sh for its EL version.
# - Checks that the EL8 and EL9 .cfg files differ from EL10's only in the
#   version.
# - Checks that EL8's and EL9's diskdetect.sh, diskrecovery.sh and
#   repodetect.sh are symlinks to EL10's, since they support all of them.
# - Checks that diskrecovery.sh has the same password policy and rules as the
#   ISO kickstarts.
# - Validates each ISO kickstart (ks/dvd/*.cfg) with ksvalidator -i, which
#   reads its ISO-only %include files (each must exist), checks that it runs
#   repodetect.sh for its EL version, and checks the shell syntax of each
#   shell script (%pre, %pre-install, %post, %onerror, %traceback), as
#   pykickstart builds it from the includes, with `bash -n`.  Also checks the
#   order of the password includes, which depend on each other.
# - Checks that EL8's and EL9's shared ISO include files are symlinks to
#   EL10's.
# - Runs ShellCheck on the helper scripts, if it's installed.

set -euo pipefail
shopt -s nullglob

ksvalidator="${1:-ksvalidator}"
repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

versions=(8 9 10)
newest=10
placeholders='BOOTPASS|KSSERVER|LINUXDIST|ROOTPASS|YUMSERVER'
rc=0

ks_dir() { echo "${repo_root}/build/distributions/RedHat/$1/x86_64/DVD/ks"; }

# normalize VERSION FILE: FILE with its EL version replaced by 'N'
normalize() {
  sed -E \
    -e "s/EL$1([^0-9]|$)/ELN\1/g" \
    -e "s#/$1/x86_64#/N/x86_64#g" \
    -e "s/'$1'/'N'/g" \
    "$2"
}

for version in "${versions[@]}"; do
  # nullglob would make a missing or empty ks/ directory pass silently.
  cfgs=("$(ks_dir "$version")"/*.cfg)
  if [ ${#cfgs[@]} -eq 0 ]; then
    echo "FAIL: EL${version}: no kickstarts in $(ks_dir "$version")"
    rc=1
  fi
  for cfg in "${cfgs[@]}"; do
    name="EL${version}/$(basename "$cfg")"
    # shellcheck disable=SC2016 # a literal password hash
    sed \
      -e 's/#ROOTPASS#/$6$salt$hash/' \
      -e 's/#BOOTPASS#/grub.pbkdf2.sha512.10000.00.00/' \
      -e 's/#[A-Z]\{1,\}#/placeholder/g' \
      "$cfg" > "${tmp}/ks.cfg"

    unknown="$(grep -oE '#[A-Z]+#' "$cfg" | grep -vxE "#(${placeholders})#" | sort -u | tr '\n' ' ' || :)"
    if [ -n "$unknown" ]; then
      echo "FAIL: ${name}: unknown placeholder(s): ${unknown}"
      rc=1
    fi

    if out="$("$ksvalidator" -e -v "RHEL${version}" "${tmp}/ks.cfg" 2>&1)"; then
      echo "ok:   ${name}"
    else
      echo "FAIL: ${name}"
      while IFS= read -r msg; do printf '      %s\n' "$msg"; done <<< "$out"
      rc=1
    fi

    # The %pre section must pass this file's EL version to repodetect.sh.
    if ! grep -qE "repodetect\.sh '${version}'" "$cfg"; then
      echo "FAIL: ${name}: does not run repodetect.sh for EL${version}"
      rc=1
    fi
    # dracut reads the `url` to find the installer's second stage.
    urls="$(grep -cE '^url ' "$cfg" || :)"
    if [ "$urls" != 1 ]; then
      echo "FAIL: ${name}: has ${urls} 'url' lines; expected 1"
      rc=1
    elif ! grep -qE "^url .*/${version}/x86_64( |$)" "$cfg"; then
      echo "FAIL: ${name}: the 'url' is not for EL${version}"
      rc=1
    fi

    if [ "$version" != "$newest" ]; then
      newest_cfg="$(ks_dir "$newest")/$(basename "$cfg")"
      if ! diff -u --label "EL${newest}/$(basename "$cfg")" --label "$name" \
          <(normalize "$newest" "$newest_cfg") <(normalize "$version" "$cfg"); then
        echo "FAIL: ${name} differs from EL${newest}'s in more than the version"
        rc=1
      fi
    fi
  done
done

# ksvalidator runs in a Python with pykickstart; use it to list the scripts.
read -r -a kspython < <(sed -n '1s/^#![[:space:]]*//p' "$(command -v "$ksvalidator")")

# The ISO kickstarts %include files from /mnt/install/repo, which only exists
# on the ISO. Check them as pykickstart reads them, which isn't the same as
# pasting each file in: a copy of dvd/ has its ISO paths pointed at the copy,
# and the /tmp files %pre writes are empty stand-ins. pykickstart drops an
# include's leading comment lines, and its first code line must have
# balanced quotes, since the parser shlex-splits it to look for %include.
for version in "${versions[@]}"; do
  dvd="$(ks_dir "$version")/dvd"
  [ -d "$dvd" ] || continue
  real="${tmp}/real/EL${version}"
  mkdir -p "${real}/install"
  : > "${real}/install/part-include"
  : > "${real}/install/repo-include"
  cp -RL "$dvd" "${real}/dvd"
  cp -L "${dvd}/../diskrecovery.sh" "${real}/"
  # /tmp first: the copy itself may be under /tmp.
  find "${real}/dvd" -type f -exec sed -i \
    -e "s#^\([[:space:]]*%include[[:space:]]\{1,\}\)/tmp/#\1${real}/install/#" \
    -e "s#/mnt/install/repo/ks/dvd/#${real}/dvd/#" \
    -e "s#^\(%include \)/mnt/install/repo/ks/diskrecovery#\1${real}/diskrecovery#" {} +

  for cfg in "${real}/dvd"/*.cfg; do
    name="EL${version}/dvd/$(basename "$cfg")"

    # -i reads each include; a missing one fails the parse.
    if out="$("$ksvalidator" -e -i -v "RHEL${version}" "$cfg" 2>&1)"; then
      echo "ok:   ${name}"
    else
      echo "FAIL: ${name}"
      while IFS= read -r msg; do printf '      %s\n' "$msg"; done <<< "$out"
      rc=1
      continue
    fi

    # %pre checks password_params, and %post includes it again.  diskrecovery.sh
    # reads the hashes that simp_password and grub_password unset: after them,
    # it would stop an unattended install at its prompt.
    order="$(sed -nE 's#^[[:space:]]*%include .*/(simp_user|password_params|diskrecovery\.sh|simp_password|grub_password)[[:space:]]*$#\1#p' "$cfg" | tr '\n' ' ')"
    expected='password_params simp_user password_params diskrecovery.sh simp_password grub_password '
    if [ "$order" != "$expected" ]; then
      echo "FAIL: ${name}: the password includes are missing or out of order"
      echo "      expected: ${expected}"
      echo "      found:    ${order}"
      rc=1
    fi

    # Write each shell script as pykickstart built it (includes and all):
    # script<N>.sh, and script<N>.hdr with its section and starting line.
    rm -f "${tmp}"/script*
    if ! out="$("${kspython[@]}" -I - "$cfg" "RHEL${version}" "$tmp" 2>&1 <<'PY'
import os, sys
from pykickstart.constants import (KS_SCRIPT_ONERROR, KS_SCRIPT_POST,
                                   KS_SCRIPT_PRE, KS_SCRIPT_PREINSTALL,
                                   KS_SCRIPT_TRACEBACK)
from pykickstart.parser import KickstartParser
from pykickstart.version import makeVersion

cfg, version, out = sys.argv[1:]
names = {KS_SCRIPT_PRE: "%pre", KS_SCRIPT_POST: "%post",
         KS_SCRIPT_TRACEBACK: "%traceback", KS_SCRIPT_PREINSTALL: "%pre-install",
         KS_SCRIPT_ONERROR: "%onerror"}
handler = makeVersion(version)
KickstartParser(handler, followIncludes=True).readKickstart(cfg)
for n, script in enumerate(handler.scripts, 1):
    if os.path.basename(script.interp) not in ("sh", "bash"):
        continue
    header = names.get(script.type, "%?")
    if script.type == KS_SCRIPT_POST and not script.inChroot:
        header += " --nochroot"
    with open(f"{out}/script{n}.sh", "w") as f:
        f.write(script.script)
    with open(f"{out}/script{n}.hdr", "w") as f:
        f.write(f"{header} (from line {script.lineno})\n")
PY
)"; then
      echo "FAIL: ${name}: could not list its scripts"
      while IFS= read -r msg; do printf '      %s\n' "$msg"; done <<< "$out"
      rc=1
      continue
    fi

    scripts=("${tmp}"/script*.sh)
    if [ ${#scripts[@]} -eq 0 ]; then
      echo "FAIL: ${name}: no shell scripts"
      rc=1
      continue
    fi

    # The %pre script must pass this file's EL version to repodetect.sh;
    # skip commented-out calls.
    if ! grep -qE "^[^#]*repodetect\.sh '${version}'" "${scripts[@]}"; then
      echo "FAIL: ${name}: does not run repodetect.sh for EL${version}"
      rc=1
    fi

    # ksvalidator doesn't parse shell, so check each script's syntax.
    for script in "${scripts[@]}"; do
      header="$(cat "${script%.sh}.hdr")"
      if out="$(bash -n "$script" 2>&1)"; then
        continue
      fi
      echo "FAIL: ${name}: shell syntax error in '${header}'"
      # bash numbers the lines from the start of the script.
      while IFS= read -r msg; do
        printf '      %s\n' "${msg#"${script}": }"
      done <<< "$out"
      rc=1
    done
  done
done

for script in diskdetect.sh diskrecovery.sh repodetect.sh; do
  reference="$(ks_dir "$newest")/${script}"
  for version in "${versions[@]}"; do
    [ "$version" = "$newest" ] && continue
    link="$(ks_dir "$version")/${script}"
    if [ ! -L "$link" ] || [ "$(readlink -f "$link")" != "$(readlink -f "$reference")" ]; then
      echo "FAIL: EL${version}/${script} is not a symlink to EL${newest}/${script}"
      rc=1
    fi
  done

  if command -v shellcheck >/dev/null; then
    if shellcheck "$reference"; then
      echo "ok:   shellcheck ${script}"
    else
      rc=1
    fi
  fi
done

# policy FILE: the pwquality.conf settings in FILE
policy() { sed -n '/^ *cat <<EOF > .*/,/^EOF$/ { /EOF/d; p; }' "$1"; }
# rules FILE: the password rules that FILE shows
rules() { sed -n "/^ *simp_pw_rules='/,/'\$/p" "$1" | sed 's/^ *simp_pw_rules=//'; }

recovery="$(ks_dir "$newest")/diskrecovery.sh"
simp_user="$(ks_dir "$newest")/dvd/include/simp_user"
if [ -z "$(policy "$recovery")" ] || [ "$(policy "$recovery")" != "$(policy "$simp_user")" ]; then
  echo "FAIL: diskrecovery.sh and dvd/include/simp_user have different password policies"
  rc=1
fi
for version in "${versions[@]}"; do
  for cfg in "$(ks_dir "$version")"/dvd/*.cfg; do
    if [ -z "$(rules "$recovery")" ] || [ "$(rules "$recovery")" != "$(rules "$cfg")" ]; then
      echo "FAIL: diskrecovery.sh and EL${version}/dvd/$(basename "$cfg") show different password rules"
      rc=1
    fi
  done
done

# The ISO include files that don't differ between EL versions.
for include in fips_check grub_password luks_keyfile mount_source \
    password_params print_functions simp_password simp_user; do
  reference="$(ks_dir "$newest")/dvd/include/${include}"
  for version in "${versions[@]}"; do
    [ "$version" = "$newest" ] && continue
    link="$(ks_dir "$version")/dvd/include/${include}"
    if [ ! -L "$link" ] || [ "$(readlink -f "$link")" != "$(readlink -f "$reference")" ]; then
      echo "FAIL: EL${version}/dvd/include/${include} is not a symlink to EL${newest}'s"
      rc=1
    fi
  done
done

if command -v shellcheck >/dev/null; then
  if shellcheck "${repo_root}/spec/kickstart/run_install.sh" "${repo_root}/spec/kickstart/lint.sh" \
      "${repo_root}/spec/kickstart/build_test_iso.sh" \
      "${repo_root}/spec/kickstart/files/bootstrap_simp_client" \
      "${repo_root}/spec/kickstart/files/simp_config_test"; then
    echo "ok:   shellcheck spec/kickstart"
  else
    rc=1
  fi
fi

exit $rc
