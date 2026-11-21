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
del port de Tlania a AlmaLinux 10, PHP 8.5 y MariaDB 11.8 (ver
[tlaniapbx/tlania-framework](https://github.com/tlaniapbx/tlania-framework)). La rama `main` contiene el
trabajo, sobre la `main` del original.

**Comandos que instala** (como root, con `dialog`):

- `tlania-change-language [es|en|fr|pt_BR|pr]`: idioma de la interfaz web, del panel y de
  `tlaniaPBX`; sin argumento lo pregunta en un menú.
- `tlania-change-sip`: elige entre chan_sip y PJSIP para el puerto 5060.

Desde 5.0.0-4 el paquete se llama `tlania-config_helpers` y reemplaza al paquete del nombre
anterior al actualizar (`Obsoletes`/`Provides`).

**Cambios respecto del original:** el spec RPM se instala en EL10.

- Las versiones 11.x de MariaDB (por ejemplo `mariadb11.8` en EL10) no proveen los nombres
  `mariadb` ni `mariadb-server`, así que el spec pide `/usr/bin/mysql` y
  `(mariadb-server or mariadb-server-any)`.
- La dependencia de archivo `/bin/cp` se reemplaza por `coreutils`: con usrmerge, dnf no puede
  resolver `/bin/cp`.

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
