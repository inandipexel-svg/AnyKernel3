# VAMR AnyKernel3 integration

This directory is the first installer integration layer for VAMR.

## Current stage: capability inventory only

The installer runs from AnyKernel3 after its recovery environment setup and
before boot-image repacking. It inventories the live installation environment:

- Android API level, release, build fingerprint and device properties.
- Mounted system/vendor/product/system_ext/odm/apex/data partitions.
- cgroup v1/v2 visibility and exposed v2 controllers in the installation environment.
- freezer interfaces visible in that environment.

When running from recovery, cgroup/freezer/SELinux observations describe the
recovery environment, not the target Android boot. Target ROM configuration is
inventoried separately from its mounted files. The scanner detects whether it
is running under Android's zygote before trusting runtime properties.
- discovered task_profiles and cgroups JSON configuration files.
- discovered init rc files that may import or apply profiles.
- root-manager and SELinux availability hints.

The inventory is written below the temporary AnyKernel working directory
(`$AKHOME/vamr/capabilities.txt`) and is also reported through the recovery UI.
When the package is flashed in `-debugging` mode, AnyKernel's debug archive can
preserve this temporary inventory for inspection.

**This stage is strictly read-only.** It does not write to /system, /vendor,
/product, /data/adb, init files, task profile JSON, cgroup configuration,
SELinux policy, or persistent module directories.

See [AUDIT.md](AUDIT.md) for the repository execution-flow audit, current module/hook constraints, historical init experiment, and the full patcher safety requirements.

## Why this is separate from AnyKernel core

Do not modify `tools/ak3-core.sh`; it is upstream AnyKernel3 infrastructure.
VAMR has its own adapter layer under `tools/vamr/`.

AnyKernel's `backup_file` and `restore_file` helpers are ramdisk-editing
conveniences that create a sibling `file~` copy. They are not a sufficient
transactional backup/restore system for mutable OEM configuration across
ROM updates. VAMR will need its own ownership manifest, original-content
backup, hashes, and conflict-aware restoration.

## Planned stages

1. Capability inventory (implemented).
2. Configuration parser and OEM/API capability normalization.
3. Non-destructive overlay or supported systemless integration backend.
4. Transactional install manifest, integrity checks and conflict-aware restore.
5. Android 13+ adapter definitions, based on AOSP source audits and runtime
   capability detection.

No mutating stage should be enabled until the target integration mechanism,
mount namespace behavior, SELinux requirements, and uninstall semantics have
been validated for the detected environment.
