# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

FHEM module (Perl) for TP-Link Kasa smart plugs (HS100, HS110, KP115) using the legacy local API: JSON commands over TCP port 9999, "encrypted" with TP-Link's XOR autokey cipher (initial key 171, 4-byte big-endian length prefix). Not a standalone program — `24_TPLinkHS110.pm` is copied into an FHEM installation's `FHEM/` directory.

- `24_TPLinkHS110.pm` — the module. Also lives in the official FHEM SVN (`trunk/fhem/FHEM/24_TPLinkHS110.pm`, maintainer VolkerKettenbach / SVN user `vk`); this repo is where development happens. `$Id$` lines are SVN keywords — don't hand-edit them. As of 2026-12-13 repo and SVN are identical.
- `24_TPLinkLB1x0.pm` — LB100/LB130 bulb module. **GitHub only, never committed to the FHEM SVN.**
- `tplink_hs110_cmd.pl` — standalone CLI using the same protocol (good for trying commands against a real plug); `tplink-smarthome-commands.txt` lists known JSON commands.
- `Loxone/` — unrelated CGI port for Loxone.

## Running / testing

- `prove -I t/lib t/` — test suite, runs without FHEM (also in GitHub Actions, `.github/workflows/test.yml`). Single file: `prove -v -I t/lib t/tplink.t`.
- `perl -I t/lib -MFHEMStub -c 24_TPLinkHS110.pm` — syntax check. `t/lib/` stubs the FHEM parts needed at compile time (`FHEMStub.pm`, `SetExtensions.pm`) plus `IO::Socket::Timeout`, and maps `JSON` to core `JSON::PP`. Add stubs there when the module starts using more of FHEM.
- Covered: cipher (against the published softScheck vector), `TPLinkHS110__hasEmeter`, `TPLinkHS110__hwVersion`, `hwMapping` units, `TPLinkHS110__evaljson`. Socket I/O and `Get`/`Set` are not covered — verify against a real plug with `./tplink_hs110_cmd.pl` (needs `IO::Socket::Timeout`, `JSON`, `Getopt::Simple`) or in FHEM via `reload 24_TPLinkHS110` and `attr <name> verbose 5`.

## Architecture

- Standard FHEM contract: `TPLinkHS110_Initialize` registers `Define/Get/Set/Undef/Delete/Attr`. Polling is a plain `InternalTimer` loop (`interval`, default 300 s) that calls `TPLinkHS110_Get` — **synchronous** socket I/O in the FHEM main loop, bounded only by attribute `timeout` (default 1 s). Unreachable plugs block FHEM; that's why `disable` is documented.
- `TPLinkHS110_SendCommand` handles framing + cipher; `TPLinkHS110__evaljson` decodes the reply.
- `TPLinkHS110_Get` writes every `system.get_sysinfo` key as a reading. Hardware versions report different units/names (e.g. `power` W vs `power_mw`); `hwMapping()` maps them per `hw_ver` (name + factor). Which hardware mapping applies is decided by `TPLinkHS110__hwVersion` (KP115 → `2.0`); realtime energy data (`emeter.get_realtime`) is fetched only for models accepted by `TPLinkHS110__hasEmeter` (HS110 and KP115, EU/UK). New models go there and possibly into `hwMapping()`.
- `encrypt`, `decrypt` and `hwMapping` are defined as global `main::` subs (no module prefix) and `24_TPLinkLB1x0.pm` defines `encrypt`/`decrypt` again — loading both causes "Subroutine redefined".
- Newer TP-Link firmware disables the port-9999 API (KLAP protocol); this module does not support that.

## Docs

The commandref is the POD (`=begin html`) at the end of the module; README.md mirrors it.
