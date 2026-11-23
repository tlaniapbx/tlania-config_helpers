# Capa de plataforma de Tlania (contrato T14.1 / T14.3a)

Esta nota es el contrato que consumen los helpers y módulos de Tlania que dependen de la plataforma (nombres de servicio, rutas, usuarios, nombres de paquete). La capa vive en el repositorio tlania-config_helpers y la instala el paquete `tlania-config-helpers` (decisión D42); tlania-framework, tlaniaPBX, tlania-firstboot y cada módulo dependen de ese paquete. La capa es de solo lectura para los demás repositorios: una clave que falta se reporta al dueño de la capa (tlania-config_helpers); no se agrega localmente ni se reemplaza por un literal.

## Archivos

| Archivo instalado | Paquete | Origen en el repositorio | Dueño y modo |
|---|---|---|---|
| `/usr/share/tlania/platform.d/debian13.conf` | `tlania-config-helpers` | tlania-config_helpers: `platform/platform.d/debian13.conf` | root:root 0644 |
| `/usr/share/tlania/libs/TlaniaPlatform.class.php` | `tlania-config-helpers` | tlania-config_helpers: `platform/TlaniaPlatform.class.php` | root:root 0644 |
| `/usr/share/tlania/platform.sh` | `tlania-config-helpers` | tlania-config_helpers: `platform/platform.sh` | root:root 0644 |
| `/var/www/html/libs/TlaniaPlatform.class.php` | tlania-framework | tlania-framework: `framework/html/libs/TlaniaPlatform.class.php` | stub de una línea para el código web |
| `/usr/sbin/tlania-service` | tlania-framework | tlania-framework: `additionals/usr/sbin/tlania-service` | root:root 0755 |

La ruta de cada archivo con `dh_install` está en `debian/tlania-config-helpers.install`; los modos y el dueño root:root son los que aplica `dh_fixperms` por defecto.

No hay detección del sistema operativo: el archivo de datos instalado *es* la plataforma. `debian13.conf` es el único archivo que se distribuye; el fixture de `tests/fixtures/platform.d/` (mismas claves, otros valores) existe solo para las pruebas y demuestra que ningún consumidor depende de un literal (T14.8).

## Formato del archivo de datos

- Líneas `clave=valor`; comentarios con `#` al inicio de la línea (se admiten espacios antes); líneas en blanco.
- Clave y valor se recortan de espacios y tabuladores; el valor puede contener `=` y `#`.
- Fin de línea: la línea termina en `\n`; un único `\r` justo antes del `\n` es parte del fin de línea (CRLF) y se quita. Cualquier otro `\r` es dato: `a=1\r\r\n` da el valor `1\r`, y una línea `\r\r` no está en blanco (es una línea sin `=`, error). PHP, shell y el lector de Python de tlania-endpointconfig2 aplican la misma regla (fixture `tests/fixtures/platform.d/parser.conf`, línea `cr.key`).
- Sin comillas ni expansión. El archivo se *lee como texto*: nunca se hace `include`, `require`, `source` ni `eval` de él.
- Son errores: una línea sin `=`, una clave fuera de `[A-Za-z0-9_.-]`, una clave repetida.
- Cuando el proceso corre con uid efectivo 0, el cargador rechaza un archivo que no sea de root o que tenga escritura para grupo u otros. La comprobación se hace sobre el descriptor abierto, el mismo que se lee (PHP: `fstat`; shell: `exec 3<` y `/dev/fd/3`), de modo que el archivo no se puede cambiar entre la comprobación y la lectura.

## API

PHP (`TlaniaPlatform`):

| Llamada | Resultado |
|---|---|
| `TlaniaPlatform::get($key)` | valor (string); `RuntimeException` que nombra la clave si es desconocida o vacía, o si el archivo no se puede leer |
| `TlaniaPlatform::unit($name)` | `get("unit.$name")` + `.service` |
| `TlaniaPlatform::pkg($name)` | `get("pkg.$name")` si existe; `$name` (identidad) solo si la clave falta en un archivo legible, seguro y bien formado; archivo ilegible, inseguro o mal formado, o `pkg.$name` vacío: `RuntimeException` |
| `TlaniaPlatform::has($key)` | `TRUE` si la clave existe y no está vacía; `FALSE` si falta o está vacía; archivo ilegible, inseguro o mal formado: `RuntimeException` |
| `TlaniaPlatform::all()` | todas las claves con las sobrescrituras aplicadas |
| `TlaniaPlatform::parseFile($path, $euid = NULL)` | uso de pruebas: analiza un archivo aplicando la regla de root al `$euid` indicado |

Shell (`. /usr/share/tlania/platform.sh`, POSIX/dash):

| Función | Resultado |
|---|---|
| `platform_get KEY` | imprime el valor; clave fuera de `[A-Za-z0-9_.-]+` (la misma `KEY_PATTERN` de PHP), desconocida o vacía, archivo ilegible, inseguro o mal formado: mensaje en stderr que nombra la clave y estado de salida 2. La clave se compara tal cual, sin procesar escapes (`platform_get 'a\056b'` es una clave inválida, no `a.b`) |
| `platform_unit NAME` | `platform_get unit.NAME` + `.service` |
| `platform_pkg_installed NAME` | estado 0 si el paquete (`pkg.NAME`, o `NAME` solo si la clave falta en un archivo legible, seguro y bien formado) está instalado según `bin.pkg_query` (`dpkg-query -W -f='${db:Status-Status}'`); 1 si no; 2 si el nombre es inválido o el archivo de datos no se puede usar |
| `platform_pkg_version NAME` | imprime la versión instalada; estado 1 si no está instalado |
| `platform_file_ok FILE EUID` | uso interno y de pruebas: aplica la regla de root con un uid dado |

Ambos analizadores aceptan exactamente los mismos archivos (lo comprueban `tests/platform_layer_test.php` y `tests/platform_sh_test.sh` con `tests/fixtures/platform.d/parser.conf`).

## Regla de sobrescritura (solo pruebas)

- PHP: `$GLOBALS['TLANIA_PLATFORM']` (array `clave => valor`) gana por clave; `$GLOBALS['TLANIA_PLATFORM_FILE']` cambia el archivo de datos. La clase no lee ninguna variable de entorno.
- Shell: `TLANIA_PLATFORM_FILE` cambia el archivo de datos solo cuando el uid efectivo no es 0. Como root, `platform.sh` la ignora y lee únicamente el archivo instalado, sea cual sea el helper que la carga (`tlania-service`, `hardware_detector`, `tlania_migration.sh`, `tlania_migration_fpbx.sh`...); además ninguna regla de sudoers la conserva (`env_reset` de sudo la elimina). `PLATFORM_DEFAULT_FILE` se asigna al cargar `platform.sh`: el entorno no la cambia; solo el script que hace `source` puede reasignarla (las pruebas de root, `tests/platform_sh_root_test.sh`, sustituyen así el archivo instalado).
- Las sobrescrituras propias de cada helper (`$GLOBALS['TLANIA_PRIV_PATHS']`, funciones `*_path()`, variables de entorno de los scripts de correo) mantienen la primera prioridad; la capa solo reemplaza el valor por defecto que hoy está escrito en el código.

## Claves

Valores de Debian 13; entre paréntesis, el valor del fixture de pruebas cuando es distinto. El comentario junto a cada valor en `debian13.conf` indica de qué spike (`docs/debian/spikes/<nombre>.md` de tlania-distro) o de qué comprobación en `tlania/base:deb13` proviene.

| Grupo | Claves |
|---|---|
| `unit.*` (sin sufijo) | `apache`=apache2 (httpd) · `php_fpm`=php8.4-fpm (php-fpm) · `mariadb`=mariadb · `cron`=cron (crond) · `ssh`=ssh (sshd) · `dhcp4`=kea-dhcp4-server (kea-dhcp4) · `tftp`=tftpd-hpa (tftp) · `imap`=cyrus-imapd · `postfix` · `fail2ban` · `ntp`=chrony (chronyd) · `prosody` · `ftp`=vsftpd · `network`=NetworkManager · `asterisk` · `dahdi` · `spamd`=spamd (spamassassin) |
| `dir.*` | `apache_conf`=/etc/apache2/conf-available · `php_fpm_confd`=/etc/php/8.4/fpm/conf.d · `php_cli_confd`=/etc/php/8.4/cli/conf.d · `php_fpm_pool`=/etc/php/8.4/fpm/pool.d · `mariadb_confd`=/etc/mysql/mariadb.conf.d · `php_sessions`=/var/lib/php/session-asterisk · `tls`=/etc/ssl/tlania · `cyrus_spool`=/var/spool/cyrus · `cyrus_lib`=/var/lib/cyrus · `cyrus_partition`=/var/spool/cyrus/mail (/var/spool/imap) · `tftp_root`=/srv/tftp · `asterisk_modules`=/usr/lib/asterisk/modules · `roundcube_share`=/usr/share/roundcube · `roundcube_etc`=/etc/roundcube · `roundcube_log`=/var/log/roundcube |
| `file.*` | `tls_cert`=/etc/ssl/tlania/tlania.crt · `tls_key`=/etc/ssl/tlania/tlania.key · `prosody_cert`=/etc/ssl/tlania/prosody.crt · `prosody_key`=/etc/ssl/tlania/prosody.key · `ca_bundle`=/etc/ssl/certs/ca-certificates.crt · `openssl_cnf`=/etc/ssl/openssl.cnf · `apache_ssl_vhost`=/etc/apache2/sites-available/tlania-ssl.conf (vhost propio de Tlania; `default-ssl.conf` es conffile de apache2, D26) · `apache_error_log`=/var/log/apache2/error.log · `mail_log`=/var/log/mail.log · `php_timezone_ini`=/etc/php/8.4/mods-available/tlania-timezone.ini · `sasldb`=/etc/sasldb2 · `sasl_smtpd_conf`=/etc/postfix/sasl/smtpd.conf · `imapd_conf`=/etc/imapd.conf · `cyrus_conf`=/etc/cyrus.conf · `tftp_defaults`=/etc/default/tftpd-hpa · `vsftpd_conf`=/etc/vsftpd.conf · `odbc_mariadb_driver`=/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so · `mariadb_socket`=/run/mysqld/mysqld.sock · `os_release`=/etc/os-release · `product_release`=/etc/tlania-release · `apt_sources`=/etc/apt/sources.list.d/tlania.sources |
| `odbc.*` | `mariadb_driver_name`=MariaDB Unicode (MariaDB): nombre de la sección del driver en `/etc/odbcinst.ini` |
| `user.*`, `group.*` | `user.php`=asterisk · `group.web`=www-data (apache) · `user.cyrus`=cyrus · `group.sasldb`=sasl (mail) · `group.tls_key`=ssl-cert (root) |
| `bin.*` | `service_wrapper`=/usr/sbin/tlania-service · `reconstruct`=/usr/lib/cyrus/bin/reconstruct (/usr/sbin/reconstruct) · `cyr_quota`=/usr/lib/cyrus/bin/quota (/usr/sbin/cyr_quota) · `cyr_expire`=/usr/lib/cyrus/bin/cyr_expire (/usr/sbin/cyr_expire) · `spamd`=/usr/sbin/spamd (/usr/bin/spamd) · `pkg_query`=/usr/bin/dpkg-query · `pkg_manager`=/usr/bin/apt-get |
| `pkg.*` (nombre lógico → paquete, D24) | `pkg.tlaniaPBX`=tlaniapbx · `pkg.tlania-email_admin`=tlania-email-admin · `pkg.tlania-my_extension`=tlania-my-extension · `pkg.tlania-config_helpers`=tlania-config-helpers · `pkg.asterisk`=tlania-asterisk · `pkg.dahdi`=tlania-dahdi-dkms · `pkg.RoundCubeMail`=roundcube · `pkg.hylafax`=hylafax-server · identidad para el resto (`pkg()` / `platform_pkg_*`) |
| `log.*`, `apt.*` | `log.mail_source`=journal (file) · `apt.testing_suite`=tlania-13-testing (tlania-testing) |

Diferencias respecto de la tabla del plan, tomadas de las mediciones: `dir.php_sessions` es `/var/lib/php/session-asterisk` (S-WEB, comprobación 4; el plan decía `sessions-tlania`); `group.sasldb` es `sasl` (S-MAIL: `/etc/sasldb2` es `root:sasl 0660`); `file.sasldb` es `/etc/sasldb2` (S-MAIL: trixie no tiene `/etc/sasl2`).

## Servicios: `tlania-service` y sudoers (T14.3a)

La única línea de sudo para servicios es:

```
sudo -n -u root /usr/sbin/tlania-service <unidad> <verbo>
```

- `<verbo>`: `status`, `is-active`, `is-enabled` para cualquier unidad; `start`, `stop`, `restart`, `reload`, `enable`, `disable` solo para `asterisk|httpd|apache2|postfix|mariadb|mysqld|prosody|openfire|hylafax|tlania-portknock`. Todo rechazo sale con estado 2 sin ejecutar nada.
- Los nombres lógicos que envía la web siguen aceptándose: `httpd`/`apache2` → `unit.apache`, `mysqld`/`mariadb` → `unit.mariadb`, `asterisk`, `postfix`, `prosody` → su clave `unit.*`; cualquier otro nombre se usa tal cual con `.service`.
- Ejecuta `close-on-exec.pl /usr/bin/systemctl <verbo> <unidad>.service`; ya no existe el respaldo SysV.
- `additionals/etc/sudoers` de tlania-framework contiene solo `/sbin/shutdown`, la regla con expresión regular anclada sobre `/usr/sbin/tlania-service` y `/usr/sbin/tlania-helper`. Ninguna regla lleva `SETENV` ni `env_keep`.

## Cómo lo consume un helper

PHP (helper de root): cargar la clase solo desde `/usr/share/tlania/libs/`, nunca desde `/var/www/html`; conservar la función `*_path()` existente y su sobrescritura de pruebas en primer lugar:

```php
require_once '/usr/share/tlania/libs/TlaniaPlatform.class.php';

function sc_path($key)
{
    if (isset($GLOBALS['TLANIA_PRIV_PATHS'][$key])) return $GLOBALS['TLANIA_PRIV_PATHS'][$key];
    switch ($key) {
    case 'apache_unit': return TlaniaPlatform::unit('apache');   // antes: 'httpd.service'
    case 'tls_cert':    return TlaniaPlatform::get('file.tls_cert');
    }
    throw new RuntimeException("unknown path key $key");
}
```

Código web: `require_once 'libs/TlaniaPlatform.class.php';` (el stub carga la copia de root).

Shell (helper de root):

```sh
. /usr/share/tlania/platform.sh
unit=$(platform_unit apache) || exit 2
cert=$(platform_get file.tls_cert) || exit 2
if platform_pkg_installed dahdi; then ...; fi
```

Pruebas: las pruebas en proceso inyectan `$GLOBALS['TLANIA_PLATFORM']` (o `$GLOBALS['TLANIA_PLATFORM_FILE']`); las pruebas que lanzan subprocesos sustituyen las rutas de la clase y del archivo de datos por las del checkout hermano `../tlania-config_helpers` (`platform/TlaniaPlatform.class.php`, `platform/platform.sh`, `platform/platform.d/debian13.conf`; patrón Sandbox) y fallan con un mensaje claro si ese checkout no está o exportan `TLANIA_PLATFORM_FILE` para el shell. Sin root, sin red y sin herramientas exclusivas de Debian.

Prohibido en los consumidores: leer `/etc/os-release` para decidir rutas, sondear `is_dir('/etc/apache2')`, volver a un literal de ruta cuando falta una clave (salvo los lectores de copias de seguridad antiguas que nombran T14.5/T14.7), y `eval`/`source` del archivo de datos.
