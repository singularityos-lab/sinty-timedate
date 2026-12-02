# sinty-timedate

A native replacement for `timedatectl` on SintyOS. It queries and sets the
system clock, timezone, hardware clock (RTC), and network-time state, and is a
drop-in for the parts of `timedatectl` people actually use.

## Why it exists

SintyOS does not boot with systemd. PID 1 is `sinit` and services are driven
through its control socket. The stock `timedatectl` refuses to do anything in that world:

    System has not been booted with systemd as init system (PID 1). Can't operate.

`sinty-timedate` talks to the kernel, the zoneinfo database, the RTC and the
`sinit` control socket directly, so it works under `sinit` with no systemd and
no D-Bus dependency, and it runs no other program. Where systemd's tool leans on `systemd-timedated`, this one:

- reads the clock via `clock_gettime` and sets it via `clock_settime`;
- resolves the timezone from the `/etc/localtime` symlink and `/etc/timezone`;
- reads and writes the RTC with the `RTC_RD_TIME` / `RTC_SET_TIME` ioctls on
  `/dev/rtc0`, then `/dev/rtc`;
- reports "synchronized" from the kernel's own `adjtimex` status;
- reports and toggles network time by starting and stopping `chrony.service`
  over `/run/atom/control.sock`.

## Usage

    sinty-timedate [status]                  show the current time settings
    sinty-timedate list-timezones            list all known timezones
    sinty-timedate set-timezone ZONE         set the system timezone (root)
    sinty-timedate set-time "Y-M-D H:M:S"     set the system clock and RTC (root)
    sinty-timedate set-ntp true|false         enable/disable network time (root)
    sinty-timedate set-local-rtc true|false   keep the RTC in local time (root)
    sinty-timedate --help

`status` prints the same fields, in the same layout, as `timedatectl`:

    $ sinty-timedate
                   Local time: Sun 2026-07-12 22:00:41 CEST
               Universal time: Sun 2026-07-12 20:00:41 UTC
                     RTC time: Sun 2026-07-12 20:00:41
                    Time zone: Europe/Rome (CEST, +0200)
    System clock synchronized: yes
                  NTP service: active
              RTC in local TZ: no

Privileged verbs check `EUID == 0` and fail with a clear message otherwise.
`set-time` refuses while network time is active, exactly as `timedatectl` does.
`set-ntp` is a no-op with a clear message when the `sinit` control socket is
not present, e.g. on a developer host.

The RTC time policy (UTC vs local) set by `set-local-rtc` is persisted in
`/etc/sinty-timedate.conf`; everything else uses the standard system files.

## Daemon

`sinty-timedated` serves the same logic over D-Bus as `org.freedesktop.timedate1`,
so the Date & Time settings and any client of the systemd API work without
`systemd-timedated`. It implements `SetTime`, `SetTimezone`, `SetLocalRTC`,
`SetNTP` and `ListTimezones`, and the `Timezone`, `LocalRTC`, `CanNTP`, `NTP`,
`NTPSynchronized`, `TimeUSec` and `RTCTimeUSec` properties.

Callers are authorized through polkit with the systemd action ids
(`org.freedesktop.timedate1.set-time` and friends) when polkit is running, and
by membership of `wheel` (or `sudo`, `admin`) when it is not. `SetTime` is
refused while network time is active, as with systemd.

Packaging files (bus policy, activation file, unit) are in `packaging/`.

## Read-only /etc

On SintyOS `/etc` is part of the verified image, so `/etc/localtime` is a
symlink to `/var/lib/singularity/localtime`. When `/etc/localtime` points at a
file outside the zoneinfo database, `set-timezone` (and `SetTimezone`) follows
that link and rewrites the persistent target, storing the zone name next to it
in `timezone`, instead of replacing `/etc/localtime` on a layer that does not
survive a reboot.

## Build

    make build            # build/sinty-timedate and build/sinty-timedated
    make test
    make check            # formatting and lint

Written in [Foundation](https://lang.foundation). Requires the Foundation SDK
1.0.0, Foundation Build and Linux. The RTC, the kernel clock state and the
sinit control socket go through `libsinty-system-core` from libsingularity,
which must be installed with its header; the `sintysystem` package binds it.
The `busservice`, `dbus`, `linux`, `sysfiles` and `texts` packages come from
the Foundation registry.

## Use of Generative AI

Maintainers may use generative AI tools as assistants while working on sinty-timedate. Non-trivial assisted commits disclose the tool, model, and scope of the work.

AI tools may assist with code comments, documentation, repetitive code, and issue triage. Maintainers make project decisions and review every assisted change before it is merged.

Use these trailers for non-trivial assisted commits:

```plain
Assisted-by: <tool>:<model-version>
AI-Scope: <what the tool generated and the prompt or a short prompt summary>
```

Single-line completions, renames, and formatting changes do not need trailers.

Coding agents must also follow [AGENTS.md](AGENTS.md) before changing files,
creating commits, or opening pull requests.
