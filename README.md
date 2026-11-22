```
  ___               _          _ 
 |_ _|___ ___  __ _| |__   ___| |
  | |/ __/ __|/ _` | '_ \ / _ \ |
  | |\__ \__ \ (_| | |_) |  __/ |
 |___|___/___/\__,_|_.__/ \___|_|
```

Tlania es una distribución y una interfaz gráfica de código abierto para sistemas de comunicaciones unificadas, basada en [Issabel](https://www.issabel.org/ "Sitio de Issabel").

Usa como núcleo el software de PBX de código abierto [Asterisk©](http://www.asterisk.org/ "Página de Asterisk").

Config Helpers
----

Este módulo contiene scripts de ayuda para configurar algunos aspectos del sistema.

Modernización (este fork)
----

Este repositorio ([tlaniapbx/tlania-config_helpers](https://github.com/tlaniapbx/tlania-config_helpers)) es parte
del port de Tlania a Debian 13 (antes AlmaLinux 10), PHP 8.4 y MariaDB 11.8 (ver
[tlaniapbx/tlania-framework](https://github.com/tlaniapbx/tlania-framework)). La rama `main` contiene el
trabajo, sobre la `main` del original.

**Comandos que instala** (como root, con `dialog`):

- `tlania-change-language [es|en|fr|pt_BR|pr]`: idioma de la interfaz web, del panel y de
  `tlaniaPBX`; sin argumento lo pregunta en un menú.
- `tlania-change-sip`: elige entre chan_sip y PJSIP para el puerto 5060.

**Capa de plataforma** (desde 5.0.0.6, decisión D42): el paquete Debian `tlania-config-helpers`
instala la capa que traduce nombres lógicos (servicios, rutas, usuarios, paquetes) a los valores
de la plataforma; tlania-framework, tlaniaPBX, tlania-firstboot y cada módulo dependen de él.

| Archivo instalado (root:root 0644) | Origen | Uso |
|---|---|---|
| `/usr/share/tlania/platform.d/debian13.conf` | `platform/platform.d/debian13.conf` | datos `clave=valor`; se leen como texto, nunca se hace `source` ni `include` |
| `/usr/share/tlania/libs/TlaniaPlatform.class.php` | `platform/TlaniaPlatform.class.php` | API PHP: `TlaniaPlatform::get()`, `unit()`, `pkg()`, `has()`, `all()` |
| `/usr/share/tlania/platform.sh` | `platform/platform.sh` | API de shell POSIX: `platform_get`, `platform_unit`, `platform_pkg_installed`, `platform_pkg_version` |

No hay detección del sistema operativo: el archivo de datos instalado es la plataforma. Como root,
el cargador rechaza un archivo de datos que no sea de root o que tenga escritura para grupo u
otros. Los helpers de root cargan la clase solo desde `/usr/share/tlania/libs/`; el código web
la carga con el stub de una línea de tlania-framework. El contrato completo (claves, API,
regla de sobrescritura para pruebas y ejemplos) está en [docs/platform-layer.md](docs/platform-layer.md).
Pruebas: `php tests/platform_layer_test.php` y `sh tests/platform_sh_test.sh`.

**Paquete Debian (rama `debian13`):** el paquete es `tlania-config-helpers` (`debian/`, formato
`3.0 (native)`, sin scripts de mantenedor). Su versión continúa la numeración del RPM (último
RPM `5.0.0-4`, primer `.deb` `5.0.0.5`). No declara `Provides`/`Replaces`/`Conflicts` con los
nombres anteriores. El spec RPM, los árboles `build/` y la CI de EL10 ya no están en esta rama.

```bash
# construir (en debian:13, desde la raíz del repositorio)
apt-get build-dep ./
dpkg-buildpackage -us -uc -b
# instalar
apt-get install ../tlania-config-helpers_*_all.deb
```

La CI es `.github/workflows/deb13.yml` (construye el paquete, ejecuta lintian, lo instala y corre
las pruebas de `tests/`).

Licencia
----

GPLv2 o posterior. Texto oficial del aviso de licencia:

>This program is free software; you can redistribute it and/or
>modify it under the terms of the GNU General Public License
>as published by the Free Software Foundation; either version 2
>of the License, or (at your option) any later version.

>This program is distributed in the hope that it will be useful,
>but WITHOUT ANY WARRANTY; without even the implied warranty of
>MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
>GNU General Public License for more details.

>You should have received a copy of the GNU General Public License
>along with this program; if not, write to the Free Software
>Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

Créditos y licencia
----

Tlania está basada en [Issabel](https://www.issabel.org/) y es software de código abierto. Este repositorio conserva las licencias y los avisos de copyright del software original (ver el archivo `LICENSE`, la etiqueta `License` del paquete y las cabeceras de cada archivo).

La modernización de esta versión (AlmaLinux 10, PHP 8.5, Asterisk 24 y MariaDB 11.8) fue realizada por **Evert Daniel Romero Garrido** ([taniapbx@gmail.com](mailto:taniapbx@gmail.com)).
