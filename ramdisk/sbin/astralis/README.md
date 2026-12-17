# Astralis Init.d Mods

This is a ramdisk-native, init-triggered script runner. It does not install
Magisk modules, modify /system, or keep a resident daemon.

## Init integration

The AnyKernel installer preserves any existing ramdisk
`/init.mt6768.rc` and appends the Astralis import exactly once:

```rc
import /init.astralis.rc
```

Android's main init configuration imports `/init.${ro.hardware}.rc`; on
merlin, `ro.hardware=mt6768`. The stock vendor configuration remains at
`/vendor/etc/init/hw/init.mt6768.rc` and is not modified or replaced.

## LMKD defaults

At `post-fs-data`, Astralis sets these DeviceConfig properties:

- `swap_free_low_percentage=10`
- `psi_partial_stall_ms=700`
- `psi_complete_stall_ms=1000`

It then sets `lmkd.reinit=1` to invoke the ROM's existing LMKD reload action.
The read-only `ro.lmk.*` defaults are not overwritten.

## Script stages

Place executable shell scripts in one of these directories:

- `/sbin/astralis/init.d/post-fs-data/`
- `/sbin/astralis/init.d/boot-completed/`

Scripts are run in lexical filename order by Android init, as root, through
`/system/bin/sh`. Use a `.sh` suffix and executable permissions. A failing
script is logged and does not prevent later scripts from running.

Example header:

```sh
#!/system/bin/sh
# Your stage-specific commands here.
exit 0
```

The runner accepts only the two declared stages and guards each stage against
duplicate execution during the same boot. Logs use the `AstralisInitD` tag.

## Timing and safety

- `post-fs-data`: system/data mounts are ready; use for boot-time sysfs or
  property adjustments that require mounted filesystems.
- `boot-completed`: framework reports boot completion; use only for late
  adjustments.
- There is intentionally no shell-script stage at `early-init`.

Scripts must be device/kernel-specific and should validate every sysfs node
before writing. Do not assume a node exists or that a write succeeded.
