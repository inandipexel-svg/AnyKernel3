# AnyKernel3 audit for VAMR

Audited repository: `inandipexel-svg/AnyKernel3`  
Branch: `Astralis`

## Existing installer execution path

1. `META-INF/com/google/android/update-binary` detects recovery vs boot mode.
2. It extracts the ZIP into the AnyKernel working directory and prepares BusyBox.
3. In recovery mode, `setup_env` discovers and mounts available Android partitions for inspection, including system, vendor, product and system_ext; APEX handling is attempted where the recovery layout supports it. The environment is restored before exit.
4. It runs `ash anykernel.sh`.
5. `anykernel.sh` sources `tools/ak3-core.sh`, applies ramdisk permissions, runs the VAMR preflight inventory, then performs `dump_boot` / `write_boot`.
6. Existing Aurelis LMKD cleanup/hook logic runs after the boot image write.
7. AnyKernel handles module installation, optional debug archive creation, environment restoration and cleanup.

The VAMR inventory is placed after AnyKernel environment setup and before boot-image modification. It is read-only and does not change the flash sequence.

The scanner distinguishes a booted Android environment from recovery by checking for zygote. In recovery, cgroup/freezer/SELinux observations are explicitly labeled as installation-environment observations; they must not be treated as proof of the target ROM's runtime mounts or policy. Android properties are read from the mounted target build.prop files in recovery rather than trusting recovery's own getprop values.

## Important existing behavior and constraints

### AnyKernel core

- `tools/ak3-core.sh` is upstream AnyKernel infrastructure and must remain unmodified.
- Its `backup_file` and `restore_file` helpers create/restore a sibling `file~` copy. They are useful for temporary ramdisk edits, but are not a durable transaction manager for system/vendor configuration that can change across OTA or ROM updates.
- Ramdisk modification should remain additive. Do not replace the OEM's main `init.rc`.

### Current module settings

Current `anykernel.sh` declares:

- `do.modules=0`
- `do.systemless=1`

The core systemless module path is gated by `do.modules=1`, so the current package does not invoke that path. If enabled, the stock AK3 helper path shown in this core is Magisk-specific: it checks `/data/adb/magisk` and writes `/data/adb/modules/ak3-helper`. It is not a universal KernelSU/APatch backend.

Therefore, VAMR must have its own installer/backend abstraction. Do not simply toggle `do.modules` and assume that it provides cross-root-manager support.

### Existing Aurelis LMKD hook

The current custom hook:

- Requires /data to be mounted and `/data/adb/ksud` to be executable.
- Installs into `/data/adb/post-fs-data.d/aurelis-lmkd.sh`.
- Uses a KernelSU-compatible resetprop backend.
- Is separate from the VAMR lifecycle patcher.

It must not be reused as a generic Task Profiles integration mechanism. Its current cleanup path removes a legacy Astralis hook; it is not a general backup/restore system for all properties or Android configuration.

### Historical ramdisk init experiment

The repository history contains an earlier init.rc import/runner experiment. The integration was subsequently removed in commit `c073726bc1514d6e0c5948a02e3b736373618645` (`Remove failed ramdisk init hook integration`). The old init runner was also removed.

Do not reintroduce that approach by blindly injecting another import into OEM init files. The VAMR design must first establish which existing Android lifecycle signals are available and which supported integration mechanism can safely activate a profile.

## VAMR patcher design requirements

1. **Capability-first:** detect actual API level, mounted partitions, cgroup mode/controllers, freezer visibility, task profile/cgroup JSON files, init rc files, SELinux mode and root-manager capabilities.
2. **No version-only branching:** API level is metadata; actual capabilities and discovered config structure determine the adapter.
3. **No destructive JSON replacement:** preserve OEM entries and ordering. Use a structure-aware parser or narrowly validated edits, not broad sed substitutions.
4. **Systemless-first:** prefer a supported overlay/module backend. Do not remount or modify dynamic/EROFS system partitions directly as a generic fallback.
5. **Manager-specific adapters:** Magisk, KernelSU variants and APatch must be detected separately. A manager is not assumed merely because `/data/adb` exists.
6. **Transactional state:** store a VAMR ownership manifest, original content, original metadata and hashes. Record exactly which files/entries VAMR owns.
7. **Conflict-aware uninstall:** restore an original only when the installed VAMR version still owns the current object. If the ROM or another module changed it later, preserve the newer content and report a conflict rather than overwriting it.
8. **Fail closed:** if /data is unavailable, the root manager is unknown, SELinux integration is unsupported, or the config cannot be parsed safely, skip the VAMR configuration patch and continue the kernel installation with a clear warning.
9. **No false Recents signal:** a custom Task Profile is useful only if Android actually applies it on the corresponding transition. Creating a profile alone does not make OomAdjuster apply it.
10. **Kernel behavior remains independent:** VAMR's kernel-side fallback classifier must continue to work when no userspace profile adapter is available.

## Current implementation status

- Added a VAMR installer entry point under `tools/vamr/`.
- Added a read-only capability scanner.
- Integrated the scanner into `anykernel.sh` before `dump_boot`.
- No system/vendor/product/data configuration is modified by this first stage.
- No kernel source, builder workflow, or AnyKernel core code was changed.
- No flash/recovery runtime test has been performed. The inventory is ready for validation through a future `-debugging` package and its debug archive.
