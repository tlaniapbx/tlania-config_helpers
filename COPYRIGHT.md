<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Copyright - tlania-config_helpers

Not legal advice and not a legal certification of compliance. Facts below come from file headers,
`NOTICE`, `THIRD_PARTY.md` and git history; unknown values are `NOASSERTION`.

Tlania PBX is an independent open source project based on Issabel 5. Original copyright notices
are kept verbatim in every file (see `docs/legal/PROVENANCE.md` for the origin of this repository).
The Tlania credit holder is Evert Daniel Romero Garrido <tlaniapbx@gmail.com>; it is recorded only for
verified own modifications or original files, never for upstream code.

## Holders per component

| Component | Holders | Original or modified | License |
|---|---|---|---|
| tlania-change-language, tlania-change-sip (inherited Issabel config helpers) | Issabel Foundation and contributors; PaloSanto Solutions S.A. (collective names from NOTICE; no per-file holder in the files) | Modified for Debian 13 | No header: license not determined |
| platform/, tests/ (files tagged with SPDX) | 2026 Evert Daniel Romero Garrido | Original Tlania | GPL-3.0-or-later (SPDX tag) |

## Original and Tlania work

- Original: No source file carries a license header. README quotes a "GPLv2 or later" notice; LICENSE is GPLv3; NOTICE declares GPL-3.0-or-later. Header evidence: none (26 files without header). Per-file original license: NOASSERTION.
- Tlania modifications: Debian 13 platform layer (platform/), the issabel-to-tlania rename of tlania-change-language and tlania-change-sip (2026-11-21), the PJSIP-only change of tlania-change-sip (2026-11-23), tests, Debian packaging (debian/), CI and documentation, all committed by Evert Daniel Romero Garrido from 2023-10 onward.

## Pending

- Files without a license header are mapped in `REUSE.toml` to `LicenseRef-Tlania-Unresolved` (license not
  determined, no license granted by the placeholder). Incident register: `tlania-distro/reports/license-audit/unresolved-licenses.csv` (UL-009).
- Logo and art under `docs/images/` have no documented license or author (media incident MED-01).
