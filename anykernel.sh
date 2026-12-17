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
set_perm 0 0 0644 $ramdisk/init.astralis.rc;
set_perm_recursive 0 0 750 750 $ramdisk/sbin;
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
append_file init.rc "import /init.astralis.rc" patch/init.rc;
write_boot;
## end boot install
