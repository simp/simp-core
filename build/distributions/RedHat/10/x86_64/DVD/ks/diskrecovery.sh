#!/bin/bash
#
# diskrecovery.sh - ask for a disk recovery passphrase and add it to the disk
#
# The ISO kickstarts (dvd/auto.cfg and dvd/min.cfg) pull this into their chroot
# %post with %include.  They send stdin/stdout/stderr to /dev/tty6, include
# simp_user (the pwquality policy) and password_params, and set simp_pw_rules
# first.  They include this before simp_password and grub_password, which unset
# the variables this reads.
#
# The network kickstarts (pupclient_x86_64.cfg and simp_server_x86_64.cfg)
# fetch it from the kickstart server and run it in the installed system:
#
#   diskrecovery.sh --network
#
# They have no other prompts and often run unattended, so each prompt then gives
# up when Enter isn't pressed within 2 minutes, and the install goes on.

if [ "${1:-}" = '--network' ]; then
  simp_pw_hash=''
  grub_pw_hash=''
  # bash's `read` gives up when Enter isn't pressed within this many seconds.
  # Typing doesn't restart the time.
  TMOUT=120

  # Puppet manages the password policy later, so only use the ISO's policy (see
  # dvd/include/simp_user) for this passphrase, and don't leave it on the host.
  recovery_policy='/etc/security/pwquality.conf.d/simp-diskrecovery.conf'
  trap 'rm -f "$recovery_policy"' EXIT
  mkdir -p "${recovery_policy%/*}"
  cat <<EOF > "$recovery_policy"
difok = 4
minlen = 15
dcredit = -1
ucredit = -1
lcredit = -1
ocredit = -1
minclass = 3
maxrepeat = 2
maxclassrepeat = 3
maxsequence = 4
gecoscheck = 1
usercheck = 1
retry = 3
enforce_for_root
EOF
  simp_pw_rules='  - at least 15 characters
  - an uppercase letter, a lowercase letter, a digit and a symbol
  - no more than 2 identical characters in a row
  - no more than 3 characters of the same class in a row (e.g. 4 lowercase letters)
  - no sequence longer than 4 characters (e.g. abcde or 12345)
  - not the user name'

  # The installer uses the main console, so ask on another one.  Without it,
  # `read` fails and the warning below is recorded.
  if [ -f /etc/.cryptcreds ] && { : < /dev/tty6; } 2>/dev/null; then
    { echo "Asking for a disk recovery passphrase on tty6 (Alt+F6) for ${TMOUT} seconds." > /dev/console; } 2>/dev/null
    exec < /dev/tty6 > /dev/tty6 2>&1
    chvt 6
    # Leave the result on the screen for a moment.
    trap 'rm -f "$recovery_policy"; sleep 5; chvt 1' EXIT
  else
    exec < /dev/null
  fi
fi

# diskdetect.sh encrypts the disk with a random key that is never shown. The
# host unlocks itself with that key (/etc/.cryptcreds), but rescue mode asks
# for a passphrase, so offer to add one that can be typed. It goes in a second
# LUKS key slot and is not stored anywhere else. With simp_opt=prompt there is
# no key file, and the disk already has the passphrase set in the installer.
if [ -f /etc/.cryptcreds ]; then
  recovery_set=''
  recovery_pause=''
  # The kickstart wrote this crypttab entry: <name> UUID=<uuid> <key file> ...
  recovery_uuid=$(awk '$3 == "/etc/.cryptcreds" { sub(/^UUID=/, "", $2); print $2; exit }' /etc/crypttab)
  recovery_dev="/dev/disk/by-uuid/${recovery_uuid}"

  # With both password hashes on the boot line, nothing else asks for input,
  # so the install may be unattended: don't ask here either.
  if [ -z "$simp_pw_hash" ] || [ -z "$grub_pw_hash" ]; then
    echo
    echo "Set a disk recovery passphrase. Rescue mode needs it to unlock the encrypted"
    echo "disk. The system does not ask for it when it boots."
    echo "Press Enter at the first prompt to skip this."
    if [ -n "${TMOUT:-}" ]; then
      echo "Press Enter within ${TMOUT} seconds at each prompt, or the install continues"
      echo "without one."
    fi
    echo "The passphrase must have:"
    echo "$simp_pw_rules"
    while true; do
      # A failed read means no usable console, or no Enter in time: stop asking
      # and warn below.
      IFS= read -rs -p 'Disk recovery passphrase: ' recovery_pw || break; echo
      [ -n "$recovery_pw" ] || break
      IFS= read -rs -p 'Retype disk recovery passphrase: ' recovery_pw2 || break; echo
      if printf '%s' "$recovery_pw" | LC_ALL=C grep -q '[^ -~]'; then
        # Other characters may be encoded differently in rescue mode.
        echo "The passphrase can only have ASCII letters, digits, symbols and spaces. Try again."
      elif [ "$recovery_pw" != "$recovery_pw2" ]; then
        echo "The passphrases do not match. Try again."
      # pwscore (libpwquality, which cryptsetup requires) checks it against
      # pwquality.conf and prints the reason when it fails.
      elif ! printf '%s\n' "$recovery_pw" | pwscore simp > /dev/null; then
        echo "The passphrase was not accepted. Try again."
      else
        # FIPS mode can't use cryptsetup's usual key derivation, Argon2.
        recovery_opts=()
        if [ "$(cat /proc/sys/crypto/fips_enabled 2>/dev/null)" = '1' ]; then
          recovery_opts=(--pbkdf pbkdf2)
        fi
        echo "Adding the passphrase to the disk..."
        if ! printf '%s' "$recovery_pw" |
            cryptsetup luksAddKey --batch-mode "${recovery_opts[@]}" --key-file /etc/.cryptcreds "$recovery_dev" -; then
          recovery_pause='yes'
        elif printf '%s' "$recovery_pw" |
            cryptsetup open --test-passphrase --key-file - "$recovery_dev"; then
          recovery_set='yes'
          echo "The disk recovery passphrase was set."
        else
          # The key slot is written, so don't suggest adding another one.
          recovery_set='unverified'
          echo "WARNING: the disk recovery passphrase was added, but could not be verified." | tee -a /root/postinstall.err
          echo "To check it after the install finishes, run: cryptsetup open --test-passphrase ${recovery_dev}" | tee -a /root/postinstall.err
          read -r -p 'Press Enter to continue. '
        fi
        break
      fi
    done
    unset recovery_pw recovery_pw2 recovery_opts
  fi

  if [ -z "$recovery_set" ]; then
    echo "WARNING: the disk recovery passphrase was NOT set, so rescue mode can't unlock the disk." | tee -a /root/postinstall.err
    echo "To set it after the install finishes, run: cryptsetup luksAddKey --key-file /etc/.cryptcreds ${recovery_dev}" | tee -a /root/postinstall.err
    # Only wait after an error: skipping it was the user's choice.
    if [ -n "$recovery_pause" ]; then
      read -r -p 'Press Enter to continue. '
    fi
  fi
  unset recovery_set recovery_pause recovery_uuid recovery_dev
fi
