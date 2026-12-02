<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Procedencia - tlania-config_helpers

Este documento no constituye asesoría legal. Registra de dónde proviene `tlania-config_helpers` para poder
rastrear la cadena de licencias. Los valores desconocidos se escriben `NOASSERTION`; ninguno se
supone.

| Dato | Valor | Evidencia |
|---|---|---|
| Repositorio de Tlania | https://github.com/tlaniapbx/tlania-config_helpers | `git remote -v`: remoto `official` |
| Proyecto original (upstream) | https://github.com/IssabelFoundation/config_helpers | Convención de nombres y `docs/legal/PROVENANCE.md` de tlania-distro; aquí no hay ningún remoto upstream configurado, por lo que no se puede comprobar con los remotos locales |
| Rama del upstream | NOASSERTION | No se puede obtener sin conexión; no hay referencias `upstream/*` |
| Commit del punto de bifurcación | NOASSERTION | El historial de git se reescribió una vez con filter-repo; no se puede obtener sin conexión |
| Primer commit local | NOASSERTION | No se puede calcular sin conexión |
| Licencia original (por evidencia) | Ningún archivo fuente lleva cabecera de licencia. El README cita un aviso «GPLv2 or later»; `LICENSE` es GPLv3; `NOTICE` declara GPL-3.0-or-later. Evidencia en cabeceras: ninguna (26 archivos sin cabecera). Licencia original por archivo: NOASSERTION. | Cabeceras de los archivos; `NOTICE`; `REUSE.toml` |

## Cambios de Tlania

Capa de plataforma para Debian 13 (platform/), el cambio de nombre de issabel a tlania en tlania-change-language y tlania-change-sip (2026-11-21), el cambio a solo PJSIP en tlania-change-sip (2026-11-23), pruebas, empaquetado de Debian (debian/), CI y documentación, todo confirmado por Evert Daniel Romero Garrido desde 2023-10.

## Notas

La cadena de origen es Elastix (PaloSanto Solutions S.A.), luego Issabel y luego Tlania PBX. Las
licencias sin determinar se registran en `reports/license-audit/unresolved-licenses.csv` del
repositorio [tlania-distro](https://github.com/tlaniapbx/tlania-distro); los archivos asignados a
`LicenseRef-Tlania-Unresolved` en `REUSE.toml` forman parte de ese registro. Evidencia y puntos
abiertos: `COPYRIGHT.md`, `REUSE.toml`, `NOTICE` y `THIRD_PARTY.md`.
