### AnyKernel3 Installer
## osm0sis @ xda-developers

### AnyKernel setup
# begin properties
properties() { '
do.devicecheck=0
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=merlin
supported.versions=
supported.patchlevels=
'; } # end properties

### AnyKernel install
# begin attributes
attributes() {
set_perm_recursive 0 0 755 644 $ramdisk/*;
} # end attributes

install_aurelis_lmkd_hook() {
  local hook_src="$patch/aurelis-lmkd.sh";
  local hook_dst="/data/adb/post-fs-data.d/aurelis-lmkd.sh";

  # Recovery may not have decrypted/mounted userdata yet.
  if ! grep -q ' /data ' /proc/mounts; then
    mount /data 2>/dev/null;
  fi;
  if ! grep -q ' /data ' /proc/mounts; then
    ui_print "WARNING: /data is not mounted; Aurelis LMKD hook was not installed.";
    return 0;
  fi;

  if [ ! -x /data/adb/ksud ]; then
    ui_print "WARNING: required resetprop backend is unavailable; Aurelis LMKD hook was not installed.";
    return 0;
  fi;

  if [ -e "$hook_dst" ] && ! grep -q 'Managed by Aurelis Nocturn AnyKernel3' "$hook_dst"; then
    ui_print "WARNING: existing $hook_dst is not owned by Aurelis; leaving it untouched.";
    return 0;
  fi;

  mkdir -p /data/adb/post-fs-data.d || {
    ui_print "WARNING: could not create /data/adb/post-fs-data.d.";
    return 0;
  };
  cp -f "$hook_src" "$hook_dst.tmp" || {
    ui_print "WARNING: could not copy Aurelis LMKD hook.";
    return 0;
  };
  chmod 0755 "$hook_dst.tmp" || {
    rm -f "$hook_dst.tmp";
    ui_print "WARNING: could not set Aurelis LMKD hook permissions.";
    return 0;
  };
  chown 0:0 "$hook_dst.tmp" 2>/dev/null;
  mv -f "$hook_dst.tmp" "$hook_dst" || {
    rm -f "$hook_dst.tmp";
    ui_print "WARNING: could not activate Aurelis LMKD hook.";
    return 0;
  };

  ui_print "Installed Aurelis LMKD hook.";
  ui_print "Thresholds apply at boot and the hook self-removes after switching away from Aurelis Nocturn.";
}

## boot shell variables
block=auto;
is_slot_device=auto;
ramdisk_compression=auto;
patch_vbmeta_flag=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh && attributes;

# VAMR platform discovery is read-only and must not block kernel flashing.
run_vamr_preflight() {
  local vamr_installer="$bin/vamr/installer.sh";
  if [ -f "$vamr_installer" ]; then
    sh "$vamr_installer" preflight || ui_print "WARNING: VAMR capability inventory failed; kernel installation will continue.";
  else
    ui_print "WARNING: VAMR installer component is missing; kernel installation will continue.";
  fi;
}

# boot install
run_vamr_preflight;
dump_boot;
write_boot;
sh "$patch/aurelis-cleanup.sh";
install_aurelis_lmkd_hook;
## end boot install
