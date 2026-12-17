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
[ -f "$ramdisk/init.astralis.rc" ] && set_perm 0 0 0644 "$ramdisk/init.astralis.rc";
[ -d "$ramdisk/sbin/astralis" ] && set_perm_recursive 0 0 0750 0750 "$ramdisk/sbin/astralis";
} # end attributes


## boot shell variables
block=auto;
is_slot_device=auto;
ramdisk_compression=auto;
patch_vbmeta_flag=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh && attributes;

# boot install
dump_boot;

# Install Astralis init integration using absolute paths. AnyKernel's
# unpack_ramdisk leaves the working directory inside $ramdisk.
ASTRALIS_INIT_RC="$ramdisk/init.rc";
ASTRALIS_PATCH="$patch/init.rc";
[ -f "$ASTRALIS_PATCH" ] || abort "Astralis init patch is missing.";
[ -f "$ramdisk/init.astralis.rc" ] || abort "Astralis init rc is missing.";
[ -f "$ASTRALIS_INIT_RC" ] || : > "$ASTRALIS_INIT_RC";
if ! grep -Fqx "import /init.astralis.rc" "$ASTRALIS_INIT_RC"; then
  printf '\nimport /init.astralis.rc\n' >> "$ASTRALIS_INIT_RC" || abort "Failed to append Astralis init import.";
fi;
grep -Fqx "import /init.astralis.rc" "$ASTRALIS_INIT_RC" || abort "Astralis init import verification failed.";
mkdir -p "$ramdisk/sbin/astralis/init.d/post-fs-data" "$ramdisk/sbin/astralis/init.d/boot-completed";
[ -f "$ramdisk/sbin/astralis/astralis-init.sh" ] || abort "Astralis init runner is missing.";
set_perm_recursive 0 0 0750 0750 "$ramdisk/sbin/astralis" || abort "Failed to set Astralis init.d permissions.";
write_boot;
## end boot install
