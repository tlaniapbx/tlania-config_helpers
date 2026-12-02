<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Copyright - tlania-config_helpers

Este documento no constituye asesoría legal ni una certificación de cumplimiento legal. Los datos
provienen de las cabeceras de los archivos, de `NOTICE`, de `THIRD_PARTY.md` y del historial de git;
los valores desconocidos se escriben `NOASSERTION`.

Tlania PBX es un proyecto independiente de código abierto basado en Issabel 5. Los avisos de
copyright originales se conservan sin cambios en cada archivo (el origen de este repositorio está
descrito en `docs/legal/PROVENANCE.md`). El titular del crédito de Tlania es Evert Daniel Romero
Garrido <tlaniapbx@gmail.com>; se registra solo para modificaciones propias verificadas o para
archivos originales, nunca para código de origen externo (*upstream*).

## Titulares por componente

| Componente | Titulares | Original o modificado | Licencia |
|---|---|---|---|
| tlania-change-language, tlania-change-sip (scripts auxiliares de configuración heredados de Issabel) | Issabel Foundation and contributors; PaloSanto Solutions S.A. (nombres colectivos de `NOTICE`; los archivos no indican titular por archivo) | Modificados para Debian 13 | Sin cabecera: licencia no determinada |
| platform/, tests/ (archivos con etiqueta SPDX) | 2026 Evert Daniel Romero Garrido | Original de Tlania | GPL-3.0-or-later (etiqueta SPDX) |

## Original y trabajo de Tlania

- **Original:** ningún archivo fuente lleva cabecera de licencia. El README cita un aviso «GPLv2 or later»; `LICENSE` es GPLv3; `NOTICE` declara GPL-3.0-or-later. Evidencia en cabeceras: ninguna (26 archivos sin cabecera). Licencia original por archivo: NOASSERTION.
- **Modificaciones de Tlania:** capa de plataforma para Debian 13 (platform/), el cambio de nombre de issabel a tlania en tlania-change-language y tlania-change-sip (2026-11-21), el cambio a solo PJSIP en tlania-change-sip (2026-11-23), pruebas, empaquetado de Debian (debian/), CI y documentación, todo confirmado (*commit*) por Evert Daniel Romero Garrido desde 2023-10.
- Los avisos de copyright, los autores, los titulares y los avisos de licencia originales se conservan sin cambios; no se quitó ni se reemplazó ninguno.
- El crédito de Tlania se añade solo para modificaciones verificadas o archivos originales, nunca para código heredado.
- El texto de la cabecera de cada archivo determina su licencia; las etiquetas de `LICENSE`, `NOTICE`, `README.md` y `debian/copyright` no la sustituyen.
- Los componentes de terceros conservan sus propios titulares y licencias (ver `THIRD_PARTY.md`).

## Archivos sin licencia determinada

Los archivos sin cabecera de licencia se asignan en `REUSE.toml` a `LicenseRef-Tlania-Unresolved`:
la licencia no está determinada y ese marcador no concede ninguna licencia. El registro de casos
pendientes está en `reports/license-audit/unresolved-licenses.csv`, en el repositorio
[tlania-distro](https://github.com/tlaniapbx/tlania-distro).

El logotipo y el arte de `docs/images/` no tienen licencia ni autor documentados: el titular
declarado es Evert Daniel Romero Garrido y la licencia no está determinada.

La distribución Tlania deriva de Issabel (Issabel Foundation and contributors), que a su vez deriva
de Elastix (PaloSanto Solutions S.A.); issabelPBX deriva de FreePBX 2.x. El linaje se conserva en
`NOTICE`. El nombre y el logotipo de Tlania, como marca, no están licenciados por la concesión de
derechos de autor.
