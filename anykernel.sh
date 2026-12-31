### ATHENA REBORN — AnyKernel3 Installer
## AnyKernel3 engine by osm0sis @ xda-developers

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


## boot shell variables
block=auto;
is_slot_device=auto;
ramdisk_compression=auto;
patch_vbmeta_flag=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh && attributes;

install_athena_init_service() {
  local daemon="/data/adb/athena/athenad";
  local init_rc="$ramdisk/init.rc";
  local service_rc="$patch/init.athena.rc";

  if ! grep -q ' /data ' /proc/mounts; then
    mount /data 2>/dev/null;
  fi;
  grep -q ' /data ' /proc/mounts || abort "Cannot register ATHENA: /data is not mounted.";
  [ -x "$daemon" ] || abort "Install the separate ATHENA daemon binary at $daemon before flashing this package.";
  [ -f "$init_rc" ] || abort "Cannot register ATHENA: ramdisk init.rc was not found.";
  [ -f "$service_rc" ] || abort "Cannot register ATHENA: init.athena.rc is missing.";
  [ -f "$patch/aurelis-network-fix.sh" ] || abort "Aurelis network fix script is missing.";

  mkdir -p /data/adb/athena || abort "Could not create ATHENA data directory.";
  cp -f "$patch/aurelis-network-fix.sh" /data/adb/athena/aurelis-network-fix.sh || abort "Could not install Aurelis network fix.";
  chown 0:0 /data/adb/athena/aurelis-network-fix.sh 2>/dev/null;
  chmod 0755 /data/adb/athena/aurelis-network-fix.sh || abort "Could not set network fix permissions.";

  cp -f "$service_rc" "$ramdisk/init.athena.rc" || abort "Could not add ATHENA init service.";
  chown 0:0 "$ramdisk/init.athena.rc" 2>/dev/null;
  chmod 0644 "$ramdisk/init.athena.rc" || abort "Could not set ATHENA init service permissions.";
  local init_body="$init_rc.athena.body";
  local init_tmp="$init_rc.athena.tmp";
  sed '/^[[:space:]]*import[[:space:]]*\/init\.athena\.rc[[:space:]]*$/d' "$init_rc" > "$init_body" || abort "Could not normalize ATHENA init imports.";
  { printf 'import /init.athena.rc\n\n'; cat "$init_body"; } > "$init_tmp" || abort "Could not prepare ATHENA init import.";
  rm -f "$init_body";
  mv -f "$init_tmp" "$init_rc" || abort "Could not register ATHENA init import.";
  ui_print "Registered ATHENA daemon with Android init.";
  ui_print "Android init will supervise and restart the independent daemon.";
}

dump_boot;
install_athena_init_service;
write_boot;
sh "$patch/athena-cleanup.sh";
## end boot install
