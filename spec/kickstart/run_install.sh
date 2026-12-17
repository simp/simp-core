#!/bin/bash
#
# Kickstart a libvirt VM with one of the SIMP kickstarts, the way a SIMP PXE
# server or the SIMP ISO would, then boot the installed host and check it.
#
# Usage: run_install.sh -v VERSION -r ROLE [-f FIRMWARE] [-F] [-C] [-S URL]
#                       [-I ISO] [-o OUTDIR]
#
#   -v VERSION   EL major version: 8, 9 or 10
#   -r ROLE      'client' (pupclient_x86_64.cfg) or 'server'
#                (simp_server_x86_64.cfg).  With -I, dvd/min.cfg or
#                dvd/auto.cfg.
#   -f FIRMWARE  'uefi' (default) or 'bios'
#   -F           Install in FIPS mode (fips=1 on the installer command line)
#   -C           Encrypt the disk (simp_disk_crypt on the installer command
#                line).  The installed host must then boot unattended.  It is
#                checked through the report that the client bootstrap stand-in
#                (files/bootstrap_simp_client) writes to its console.  Types a
#                disk recovery passphrase when the installer asks for one (not
#                with -I, which doesn't ask).
#   -S URL       Install the SIMP packages from this yum repository, check that
#                they're installed, and run `simp config` on the installed host.
#                Only for servers, without -C or -I.  Without it, the server finds no SIMP
#                repository, and must install without the packages and record
#                that.
#   -I ISO       Install from this ISO, made by build_test_iso.sh for the same
#                VERSION and ROLE, with both passwords set from the boot
#                parameters.  Nothing comes from the network.  The host is
#                checked through its report, with or without -C.
#   -o OUTDIR    Where to put the disk image and logs (default: a new
#                directory under /var/tmp)
#
# Needs root, libvirt with an active 'default' network, virt-install,
# python3, openssl, and guestfish, and xorriso with -I.  Without -I, the OS comes from the AlmaLinux mirrors,
# and EPEL and OpenVox from their public repositories (see
# ks_test_server.py).
#
# Environment:
#
#   INSTALL_TIMEOUT  Minutes to wait for the installation (default: 60)
#   BOOT_TIMEOUT     Seconds to wait for the installed host to boot
#                    (default: 600)
#   KEEP_VM          Set to 'yes' to keep the VM and disk image afterwards
#   TYPE_RECOVERY    Set to 'no' to leave the disk recovery passphrase prompt
#                    unanswered with -C, as an unattended install does (only
#                    for clients)
#   KS_PORT          Port for the test kickstart/yum server (default: 8443)

set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"

version=''
role=''
firmware='uefi'
fips=0
crypt=''
simp_repo=''
iso=''
outdir=''

while getopts 'v:r:f:FCS:I:o:' opt; do
  case "$opt" in
    v) version="$OPTARG" ;;
    r) role="$OPTARG" ;;
    f) firmware="$OPTARG" ;;
    F) fips=1 ;;
    C) crypt=' simp_disk_crypt' ;;
    S) simp_repo="$OPTARG" ;;
    I) iso="$OPTARG" ;;
    o) outdir="$OPTARG" ;;
    *) sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; exit 2 ;;
  esac
done

case "$version" in 8|9|10) ;; *) echo "ERROR: -v must be 8, 9 or 10" >&2; exit 2 ;; esac
case "$role" in
  client) ks_file='pupclient_x86_64.cfg' ;;
  server) ks_file='simp_server_x86_64.cfg' ;;
  *) echo "ERROR: -r must be 'client' or 'server'" >&2; exit 2 ;;
esac
case "$firmware" in uefi|bios) ;; *) echo "ERROR: -f must be 'uefi' or 'bios'" >&2; exit 2 ;; esac
if [ -n "$iso" ]; then
  case "$role" in
    client) ks_file='dvd/min.cfg' ;;
    server) ks_file='dvd/auto.cfg' ;;
  esac
  [ -f "$iso" ] || { echo "ERROR: ${iso} not found" >&2; exit 2; }
fi
if [ -n "$simp_repo" ] && { [ "$role" != 'server' ] || [ -n "${crypt}${iso}" ]; }; then
  echo "ERROR: -S is only supported with -r server, without -C or -I" >&2
  exit 2
fi
# Whether to type a disk recovery passphrase.
recovery=''
if [ -n "$crypt" ] && [ -z "$iso" ] && [ "${TYPE_RECOVERY:-yes}" = 'yes' ]; then
  recovery='yes'
fi
# The server's report service is added to its disk, which takes the recovery
# passphrase when the disk is encrypted.
if [ -n "$crypt" ] && [ "$role" = 'server' ] && [ -z "${iso}${recovery}" ]; then
  echo "ERROR: TYPE_RECOVERY=no is not supported with -C -r server" >&2
  exit 2
fi
# Whether the host reports on itself; otherwise guestfish reads its disk.
report=''
if [ -n "${crypt}${iso}" ]; then
  report='yes'
fi

install_timeout="${INSTALL_TIMEOUT:-60}"
boot_timeout="${BOOT_TIMEOUT:-600}"
os_mirror='https://repo.almalinux.org/almalinux'
ks_dir="${repo_root}/build/distributions/RedHat/${version}/x86_64/DVD/ks"
name="simp-ks-el${version}-${role}-${firmware}${crypt:+-crypt}${iso:+-iso}"
port="${KS_PORT:-8443}"

[ -f "${ks_dir}/${ks_file}" ] || { echo "ERROR: ${ks_dir}/${ks_file} not found" >&2; exit 1; }

if [ -z "$outdir" ]; then
  outdir="$(mktemp -d "/var/tmp/${name}.XXXXXX")"
fi
mkdir -p "$outdir"
outdir="$(cd "$outdir" && pwd)"
chmod 0755 "$outdir"

log() { echo "[$(date -u +%H:%M:%S)] $*"; }

# The disk recovery passphrase to type (letters, digits and '-' only).
recovery_pass='Kb7-Wm3-Xq9-Tz4-Hd'
typist_pid=''

# Wait for diskrecovery.sh's prompt on the installer's tty6, and answer it on
# the VM's keyboard.
type_recovery_pass() {
  local char i _
  local -a keys
  until grep -q 'Asking for a disk recovery passphrase' "$1" 2>/dev/null; do
    sleep 2
  done
  sleep 10
  for _ in prompt retype; do
    for ((i = 0; i < ${#recovery_pass}; i++)); do
      char="${recovery_pass:i:1}"
      case "$char" in
        -) keys=(KEY_MINUS) ;;
        [[:upper:]]) keys=(KEY_LEFTSHIFT "KEY_${char}") ;;
        *) keys=("KEY_${char^^}") ;;
      esac
      virsh send-key "$name" --codeset linux "${keys[@]}" >/dev/null
      sleep 0.3
    done
    virsh send-key "$name" --codeset linux KEY_ENTER >/dev/null
    sleep 3
  done
}

server_pid=''
cleanup() {
  local rc=$?
  set +e
  [ -n "$server_pid" ] && kill "$server_pid" 2>/dev/null
  [ -n "$typist_pid" ] && kill "$typist_pid" 2>/dev/null
  if [ "${KEEP_VM:-no}" != 'yes' ]; then
    virsh destroy "$name" >/dev/null 2>&1
    virsh undefine "$name" --nvram >/dev/null 2>&1
    rm -f "${outdir}/disk.qcow2"
  fi
  exit $rc
}
trap cleanup EXIT

log "Generating test credentials"
root_pass_hash="$(openssl passwd -6 "$(openssl rand -hex 16)")"
boot_pass_hash="$(python3 -I -c '
import hashlib, os
salt = os.urandom(64)
digest = hashlib.pbkdf2_hmac("sha512", os.urandom(16), salt, 10000, 64)
print("grub.pbkdf2.sha512.10000.%s.%s" % (salt.hex().upper(), digest.hex().upper()))
')"

disks=(--disk "path=${outdir}/disk.qcow2,size=30,format=qcow2,bus=virtio")
if [ -n "$iso" ]; then
  # Boot the installer with the arguments that the ISO's boot menus pass (see
  # isolinux.cfg and grub.cfg), and the password hashes.
  volume_id="$(xorriso -indev "$iso" -pvd_info 2>/dev/null | sed -n "s/^Volume Id *: *//p")"
  [ -n "$volume_id" ] || { echo "ERROR: Could not read the volume ID of ${iso}" >&2; exit 1; }
  rm -f "${outdir}/vmlinuz" "${outdir}/initrd.img"
  xorriso -osirrox on -indev "$iso" \
    -extract /images/pxeboot/vmlinuz "${outdir}/vmlinuz" \
    -extract /images/pxeboot/initrd.img "${outdir}/initrd.img" \
    -extract "/ks/${ks_file}" "${outdir}/${ks_file##*/}" 2>/dev/null
  chmod u+w "${outdir}/vmlinuz" "${outdir}/initrd.img" "${outdir}/${ks_file##*/}"
  kernel_args="inst.stage2=hd:LABEL=${volume_id} inst.ks=hd:LABEL=${volume_id}:/ks/${ks_file} fips=${fips}${crypt} simp_install=auto simp_password_hash=${root_pass_hash} simp_grub_password_hash=${boot_pass_hash} inst.text console=ttyS0,115200"
  disks+=(--disk "path=$(readlink -f "$iso"),device=cdrom,readonly=on")
else
  host_ip="$(virsh net-dumpxml default | sed -n "s/.*<ip address='\([0-9.]*\)'.*/\1/p" | head -1)"
  [ -n "$host_ip" ] || { echo "ERROR: Could not find the libvirt 'default' network address" >&2; exit 1; }

  # A firewalld host (e.g. a Fedora workstation) blocks guests from reaching the
  # test server; GitHub's Ubuntu runners don't run firewalld.
  if command -v firewall-cmd >/dev/null && firewall-cmd --state >/dev/null 2>&1; then
    firewall-cmd --zone=libvirt --add-port="${port}/tcp" >/dev/null
  fi

  openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj "/CN=${host_ip}" \
    -keyout "${outdir}/server.key" -out "${outdir}/server.crt" 2>/dev/null

  server_opts=()
  if [ -n "$simp_repo" ]; then
    server_opts=(--simp-repo-url "$simp_repo")
  fi

  log "Starting the kickstart/yum test server on https://${host_ip}:${port}/"
  python3 -I "${script_dir}/ks_test_server.py" \
    --listen "$host_ip" --port "$port" \
    --cert "${outdir}/server.crt" --key "${outdir}/server.key" \
    --ks-dir "$ks_dir" --extra-dir "${script_dir}/files" \
    --set "KSSERVER=${host_ip}:${port}" \
    --set "YUMSERVER=${host_ip}:${port}" \
    --set "LINUXDIST=AlmaLinux" \
    --set "ROOTPASS=${root_pass_hash}" \
    --set "BOOTPASS=${boot_pass_hash}" \
    "${server_opts[@]}" \
    > "${outdir}/ks_test_server.log" 2>&1 &
  server_pid=$!

  for _ in $(seq 1 30); do
    curl -kfsS -o /dev/null "https://${host_ip}:${port}/ks/${ks_file}" 2>/dev/null && break
    sleep 1
  done
  curl -kfsS -o "${outdir}/${ks_file}" "https://${host_ip}:${port}/ks/${ks_file}"

  # Boot the installer's kernel and initrd directly, with the arguments a SIMP
  # PXE server passes (see pupmod-simp-tftpboot), the way PXE boot does.
  log "Downloading the EL${version} installer kernel and initrd"
  curl -fsSL -o "${outdir}/vmlinuz" "${os_mirror}/${version}/BaseOS/x86_64/os/images/pxeboot/vmlinuz"
  curl -fsSL -o "${outdir}/initrd.img" "${os_mirror}/${version}/BaseOS/x86_64/os/images/pxeboot/initrd.img"

  kernel_args="inst.ks=https://${host_ip}:${port}/ks/${ks_file} inst.noverifyssl fips=${fips} inst.text console=ttyS0,115200${crypt}"
fi

boot_opts=()
if [ "$firmware" = 'uefi' ]; then
  boot_opts=(--boot uefi)
fi

virsh destroy "$name" >/dev/null 2>&1 || :
virsh undefine "$name" --nvram >/dev/null 2>&1 || :
# virtlogd writes the serial console logs here.
consoledir="${outdir}/console"
rm -rf "${outdir}/disk.qcow2" "$consoledir"
mkdir "$consoledir"
if command -v selinuxenabled >/dev/null && selinuxenabled; then
  chcon -t virt_log_t "$consoledir"
fi

log "Installing ${name} (timeout: ${install_timeout} minutes)"
log "Installer console: ${outdir}/install-ttyS0.log"
if [ -n "$recovery" ]; then
  type_recovery_pass "${consoledir}/ttyS0.log" &
  typist_pid=$!
fi
install_rc=0
virt-install \
  --name "$name" \
  --memory 4096 \
  --vcpus 2 \
  --cpu host-passthrough \
  --osinfo detect=off,name=linux2022 \
  "${disks[@]}" \
  --check disk_size=off \
  --network network=default,model=virtio \
  "${boot_opts[@]}" \
  --install "kernel=${outdir}/vmlinuz,initrd=${outdir}/initrd.img,kernel_args=${kernel_args},kernel_args_overwrite=yes" \
  --graphics none \
  --serial "file,path=${consoledir}/ttyS0.log" \
  --serial "file,path=${consoledir}/ttyS1.log" \
  --noautoconsole \
  --noreboot \
  --wait "$install_timeout" || install_rc=$?

cp "${consoledir}/ttyS0.log" "${outdir}/install-ttyS0.log" 2>/dev/null || :

if [ $install_rc -ne 0 ]; then
  log "ERROR: The installation did not finish (virt-install exit code ${install_rc})"
  tail -n 60 "${outdir}/install-ttyS0.log" 2>/dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' || :
  exit 1
fi

if grep -qE 'An error occurred|Traceback|Pane is dead' "${outdir}/install-ttyS0.log"; then
  log "ERROR: The installer reported an error"
  tail -n 60 "${outdir}/install-ttyS0.log" | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'
  exit 1
fi

export LIBGUESTFS_BACKEND=direct

# luks_partition: print the host's encrypted partition.
luks_partition() {
  local partition
  for partition in $(guestfish --ro -a "${outdir}/disk.qcow2" run : list-partitions); do
    if [ "$(guestfish --ro -a "${outdir}/disk.qcow2" run : vfs-type "$partition")" = 'crypto_LUKS' ]; then
      echo "$partition"
      return
    fi
  done
  return 1
}

# add_service SCRIPT SERVICE [PASSPHRASE]: install these files/ on the host's
# disk, and enable the service.  Give the passphrase of an encrypted disk.
# guestfish doesn't set SELinux labels, so copy them from files of the same kind.
add_service() {
  local script="$1" service="$2" passphrase="${3:-}" partition
  local -a mount=(-i) commands=(
    copy-in "${script_dir}/files/${script}" /usr/local/sbin
    : copy-in "${script_dir}/files/${service}" /etc/systemd/system
    : chmod 0755 "/usr/local/sbin/${script}"
    : chown 0 0 "/usr/local/sbin/${script}"
    : chown 0 0 "/etc/systemd/system/${service}"
    : copy-attributes /usr/bin/env "/usr/local/sbin/${script}" xattributes:true
    : copy-attributes /usr/lib/systemd/system/multi-user.target "/etc/systemd/system/${service}" xattributes:true
    : ln-s "/etc/systemd/system/${service}" "/etc/systemd/system/multi-user.target.wants/${service}"
  )
  if [ -n "$passphrase" ]; then
    # Mount the root volume (see diskdetect.sh) rather than inspect the disk
    # with -i and --key: on some libguestfs builds (Ubuntu 26.04's) inspection
    # fails on the /etc/crypttab options that the installer adds for kdump.
    partition="$(luks_partition)" || { log "ERROR: no encrypted partition found"; exit 1; }
    mount=(--keys-from-stdin)
    commands=(run : luks-open "$partition" root : vg-activate-all true
      : mount /dev/VolGroup00/RootVol / : "${commands[@]}")
  fi
  printf '%s\n' "$passphrase" | guestfish --rw "${mount[@]}" -a "${outdir}/disk.qcow2" "${commands[@]}"
}

# Nothing can log in to the host, so add a service for what has to run on it.
# The client kickstart and the test ISO install the report service themselves.
if [ -n "$simp_repo" ]; then
  log "Adding a service that runs simp config to the installed host"
  add_service simp_config_test simp_config_test.service
elif [ -n "$crypt" ] && [ "$role" = 'server' ] && [ -z "$iso" ]; then
  log "Adding the report service to the installed host"
  add_service bootstrap_simp_client simp_client_bootstrap.service "$recovery_pass"
fi

# The installed host's kernel console is ttyS1 (see the kickstart's
# `bootloader --append`), so the boot and login prompt show up there.  The ISO
# kickstarts set no serial console; their host's report shows that it booted.
log "Booting the installed host (timeout: ${boot_timeout} seconds)"
log "Host console: ${outdir}/boot-ttyS1.log"
virsh start "$name" >/dev/null
booted=no
booted_pattern='login:'
if [ -n "$iso" ]; then
  booted_pattern='simp-ks-report: '
fi
for _ in $(seq 1 "$((boot_timeout / 5))"); do
  if grep -q "$booted_pattern" "${consoledir}/ttyS1.log" 2>/dev/null; then
    booted=yes
    break
  fi
  sleep 5
done
# Give first-boot services (the SIMP client bootstrap, simp config) time to
# finish.
if [ "$booted" = yes ]; then
  if [ -n "$report" ] || [ -n "$simp_repo" ]; then
    # Wait for the bootstrap stand-in's report (see below), or for
    # simp_config_test to finish.
    for _ in $(seq 1 84); do
      grep -q 'simp-ks-report: end' "${consoledir}/ttyS1.log" 2>/dev/null && break
      sleep 5
    done
  else
    sleep 30
  fi
fi
cp "${consoledir}/ttyS1.log" "${outdir}/boot-ttyS1.log" 2>/dev/null || :
if [ -n "$iso" ]; then
  # The installer may keep its own serial console for the installed host.
  cp "${consoledir}/ttyS0.log" "${outdir}/boot-ttyS0.log" 2>/dev/null || :
fi
virsh shutdown "$name" >/dev/null 2>&1 || :
for _ in $(seq 1 60); do
  [ "$(virsh domstate "$name" 2>/dev/null)" = 'shut off' ] && break
  sleep 2
done
virsh destroy "$name" >/dev/null 2>&1 || :

if [ "$booted" != yes ]; then
  log "ERROR: The installed host did not boot (no '${booted_pattern}' on its console)"
  tail -n 60 "${outdir}"/boot-ttyS*.log 2>/dev/null || :
  exit 1
fi

log "Inspecting the installed host"
failures=()
check() {
  local desc="$1" pattern="$2" file="${3:-${outdir}/inspect.txt}"
  if grep -qE "$pattern" "$file"; then
    log "PASS: ${desc}"
  else
    log "FAIL: ${desc}"
    failures+=("$desc")
  fi
}

if [ -n "$crypt" ]; then
  # guestfish can't inspect the encrypted disk without its key (inside it and
  # its initramfs) or a recovery passphrase, which isn't always set.  Check that
  # the disk is encrypted, and check the running host through the report that
  # the bootstrap stand-in (files/bootstrap_simp_client) writes to the console.
  # Booting above showed that the host unlocks the disk unattended.
  partitions="$(guestfish --ro -a "${outdir}/disk.qcow2" run : list-partitions)"
  {
    echo 'run'
    for partition in $partitions; do
      echo "-echo ${partition}"
      echo "-vfs-type ${partition}"
    done
  } | guestfish --ro -a "${outdir}/disk.qcow2" > "${outdir}/luks.txt" 2>&1 || :
  cat "${outdir}/luks.txt"
  check 'the disk is encrypted' 'crypto_LUKS' "${outdir}/luks.txt"

  # Unlock the disk from outside the host, as rescue mode does.
  if [ -n "$recovery" ]; then
    if printf '%s\n' "$recovery_pass" | guestfish --ro --keys-from-stdin \
        -a "${outdir}/disk.qcow2" run : luks-open-ro "$(luks_partition)" recovery \
        > "${outdir}/recovery.txt" 2>&1; then
      echo 'unlocked' >> "${outdir}/recovery.txt"
    fi
    cat "${outdir}/recovery.txt"
  fi
fi

if [ -n "$report" ]; then
  sed -n 's/\r$//; s/^.*simp-ks-report: //p' "${outdir}/boot-ttyS1.log" > "${outdir}/inspect.txt"
  check 'the host reported on itself' '^end$'
fi
if [ -n "$crypt" ]; then
  if [ -n "$recovery" ]; then
    check 'the recovery passphrase unlocks the disk' '^unlocked$' "${outdir}/recovery.txt"
    check 'no recovery passphrase warning was recorded' '^postinstall=none$'
  else
    check 'the missing recovery passphrase was recorded' \
      '^postinstall=WARNING: the disk recovery passphrase was NOT set'
  fi
  check 'the recovery script and its password policy were removed' \
    '^recovery_files_left=none$'
  # One entry for the volume, with the key file, and without 'discard'.
  check 'crypttab has one entry' '^1$' <(grep -c '^crypttab=' "${outdir}/inspect.txt")
  check 'crypttab unlocks the disk with the key file' \
    '^crypttab=[^[:space:]]+[[:space:]]+UUID=[^[:space:]]+[[:space:]]+/etc/\.cryptcreds[[:space:]]+[^[:space:]]+$'
  check 'crypttab does not set discard' '^0$' \
    <(grep -cE '^crypttab=.*[[:space:],]discard(,|$)' "${outdir}/inspect.txt")
  # kdump's dump target is on the encrypted disk.  From EL9 on, kdump needs an
  # option that the installer sets in crypttab to start (see simp-core#1040).
  if [ "$version" != 8 ]; then
    check 'crypttab keeps the link-volume-key option' \
      '^crypttab=.*[[:space:],]link-volume-key=[^[:space:],]+(,|$)'
  fi
fi
if [ -n "$report" ]; then
  check 'kdump.service did not fail' '^kdump=[^/]*/(active|inactive)$'
  if [ "$fips" = 1 ]; then
    check 'the kernel runs in FIPS mode' '^fips_enabled=1'
  fi
else
  guestfish --ro -a "${outdir}/disk.qcow2" -i <<'EOF' > "${outdir}/inspect.txt" 2>&1 || :
-sh "rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' openvox-agent openvox-server simp simp-adapter || :"
-sh "echo fips_kernel_arg=$(grep -o 'fips=[01]' /etc/kernel/cmdline /boot/loader/entries/*.conf /etc/default/grub 2>/dev/null | sort -u | tr '\n' ' ')"
-sh "echo crypto_policy=$(cat /etc/crypto-policies/config 2>/dev/null)"
-sh "echo selinux=$(sed -n 's/^SELINUX=//p' /etc/selinux/config)"
-sh "echo bootstrap_test=$(cat /root/simp_client_bootstrap_test 2>/dev/null)"
-sh "echo simp_not_installed=$(test -f /root/SIMP_NOT_INSTALLED && echo yes || echo no)"
-sh "echo openvox_version=$(/opt/puppetlabs/bin/puppet --version 2>/dev/null)"
-cat /root/ks-post.log
EOF
fi
cat "${outdir}/inspect.txt"

# dvd/min.cfg installs a host without an agent, and with SELinux permissive.
selinux_mode='enforcing'
if [ -n "$iso" ] && [ "$role" = 'client' ]; then
  selinux_mode='permissive'
else
  check 'openvox-agent 9 is installed' '^openvox-agent-9\.'
  check 'the OpenVox agent runs' '^openvox_version=9\.'
fi
check "SELinux is ${selinux_mode}" "^selinux=${selinux_mode}"
if [ -n "$report" ]; then
  check "SELinux is ${selinux_mode} on the running host" "^selinux_mode=${selinux_mode^}"
fi
if [ -n "$iso" ]; then
  # The two boot parameters set the passwords, and nothing asked for them.
  check "the simp user's password is the one from the boot parameter" '^ok$' \
    <(grep -qxF "simp_password=${root_pass_hash}" "${outdir}/inspect.txt" && echo ok)
  check 'the GRUB password is the one from the boot parameter' '^ok$' \
    <(grep -qxF "grub_password=${boot_pass_hash}" "${outdir}/inspect.txt" && echo ok)
  # The recovery passphrase is the only thing an unattended install leaves out.
  # print_warn and print_err record the bare message, so count every line.
  check 'no unexpected warning was recorded' '^0$' \
    <(grep '^postinstall=' "${outdir}/inspect.txt" |
      grep -Ecv '^postinstall=(none|WARNING: the disk recovery passphrase was NOT set|To set it after the install finishes, run: cryptsetup luksAddKey )')
fi
if [ "$role" = 'server' ]; then
  check 'openvox-server 9 is installed' '^openvox-server-9\.'
  if [ -n "$iso" ]; then
    check 'simp is installed' '^simp-[0-9]'
    check 'simp-adapter is installed' '^simp-adapter-[0-9]'
    check 'the host is marked as installed from the ISO' '^iso_install=yes$'
    check "dnf can read the host's own repositories" '^dnf_makecache=0$'
  elif [ -n "$simp_repo" ]; then
    check 'simp is installed' '^simp-[0-9]'
    check 'simp-adapter is installed' '^simp-adapter-[0-9]'
    check 'no missing SIMP repository is recorded' '^simp_not_installed=no'

    guestfish --ro -a "${outdir}/disk.qcow2" -i <<'EOF' > "${outdir}/simp-config.txt" 2>&1 || :
-sh "echo simp_config_rc=$(cat /root/simp_config_test.rc 2>/dev/null)"
-sh "ls /root/.simp/simp_conf.yaml /etc/puppetlabs/code/environments/production/data/simp_config_settings.yaml /etc/puppetlabs/code/environments/production/data/hosts/puppet.simp.test.yaml || :"
-cat /root/simp_config_test.log
EOF
    cat "${outdir}/simp-config.txt"
    check 'simp config succeeded' '^simp_config_rc=0$' "${outdir}/simp-config.txt"
    check 'simp config saved its answers' '^/root/\.simp/simp_conf\.yaml$' "${outdir}/simp-config.txt"
    check 'simp config wrote the global hieradata' '^/etc/puppetlabs/.*/data/simp_config_settings\.yaml$' "${outdir}/simp-config.txt"
    check "simp config wrote the server's hieradata" '^/etc/puppetlabs/.*/data/hosts/puppet\.simp\.test\.yaml$' "${outdir}/simp-config.txt"
  else
    check 'the missing SIMP repository is recorded' '^simp_not_installed=yes'
  fi
else
  check 'the SIMP client bootstrap ran on first boot' '^bootstrap_test=SIMP client bootstrap stand-in ran'
fi
if [ "$fips" = 1 ]; then
  check 'FIPS mode is configured' '^crypto_policy=FIPS'
  # The ISO kickstarts set no kernel console on ttyS1.  /proc/sys/crypto, checked
  # above, covers it.
  if [ -z "$iso" ]; then
    check 'the host booted with fips=1' 'Command line:.* fips=1' "${outdir}/boot-ttyS1.log"
  fi
fi

if [ ${#failures[@]} -gt 0 ]; then
  log "${#failures[@]} check(s) failed"
  exit 1
fi
log "All checks passed"
