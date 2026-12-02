<?php
/*
 * Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 *
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
/*
 * Capa de plataforma de Tlania: los nombres de servicios, rutas, usuarios y paquetes que
 * cambian de una plataforma a otra, leídos desde un único archivo de datos. No hay detección
 * del sistema operativo: el archivo de datos instalado es la plataforma.
 *
 * Archivo de datos: /usr/share/tlania/platform.d/debian13.conf, líneas "clave=valor", comentarios
 * con "#", líneas en blanco; sin comillas ni expansión; la clave y el valor se recortan de espacios
 * y tabuladores; un valor puede contener "="; un CR justo antes del salto de línea es el fin de
 * línea, cualquier otro CR es dato. El archivo se analiza, nunca se incluye, se ejecuta con source
 * ni se evalúa. Su gemelo en shell es /usr/share/tlania/platform.sh y acepta exactamente los mismos
 * archivos.
 *
 * Ubicación: esta copia canónica pertenece a root bajo /usr/share/tlania/libs/; los auxiliares de
 * root la cargan solo desde ahí. El código web la carga mediante el stub de una línea
 * /var/www/html/libs/TlaniaPlatform.class.php.
 *
 * Sustituciones para pruebas (no se lee ninguna variable de entorno):
 *   $GLOBALS['TLANIA_PLATFORM']      arreglo clave => valor, prevalece por clave
 *   $GLOBALS['TLANIA_PLATFORM_FILE'] ruta de otro archivo de datos
 * Cuando el uid efectivo es 0, el archivo de datos debe pertenecer a root y no ser escribible por
 * el grupo ni por otros; de lo contrario se rechaza.
 */
if (!class_exists('TlaniaPlatform', FALSE)) {

final class TlaniaPlatform
{
    const DEFAULT_FILE = '/usr/share/tlania/platform.d/debian13.conf';
    const KEY_PATTERN = '/^[A-Za-z0-9_.-]+$/';

    /** @var array path => array('sig' => string, 'map' => array) */
    private static $cache = array();

    /**
     * Valor de una clave. Lanza RuntimeException con el nombre de la clave cuando es desconocida o está vacía.
     */
    public static function get($key)
    {
        $key = (string)$key;
        $override = self::overrides();
        if (array_key_exists($key, $override)) {
            $v = (string)$override[$key];
            if ($v === '') throw new RuntimeException("Tlania platform key '$key' is empty (override)");
            return $v;
        }
        $map = self::fileMapFor($key);
        if (!array_key_exists($key, $map))
            throw new RuntimeException("Tlania platform key '$key' is unknown (".self::dataFile().")");
        if ($map[$key] === '')
            throw new RuntimeException("Tlania platform key '$key' is empty (".self::dataFile().")");
        return $map[$key];
    }

    /** Unidad de systemd de un servicio lógico: get("unit.$name") más ".service". */
    public static function unit($name)
    {
        return self::get("unit.$name").'.service';
    }

    /**
     * Nombre de paquete de un nombre lógico: pkg.<nombre> cuando existe; el propio nombre cuando la
     * clave no está en un archivo de datos legible, seguro y bien formado. Un archivo ilegible,
     * inseguro o mal formado, o un pkg.<nombre> vacío, lanza RuntimeException.
     */
    public static function pkg($name)
    {
        $name = (string)$name;
        $key = "pkg.$name";
        if (!array_key_exists($key, self::overrides()) && !array_key_exists($key, self::fileMapFor($key)))
            return $name;
        return self::get($key);
    }

    /**
     * TRUE cuando la clave se resuelve a un valor no vacío, FALSE cuando falta o está vacía. Un
     * archivo de datos ilegible, inseguro o mal formado lanza RuntimeException.
     */
    public static function has($key)
    {
        $key = (string)$key;
        $override = self::overrides();
        if (array_key_exists($key, $override)) return (string)$override[$key] !== '';
        $map = self::fileMapFor($key);
        return array_key_exists($key, $map) && $map[$key] !== '';
    }

    /** Todas las claves del archivo de datos, con las sustituciones aplicadas. */
    public static function all()
    {
        $map = self::fileMap();
        foreach (self::overrides() as $k => $v) $map[(string)$k] = (string)$v;
        return $map;
    }

    /**
     * Analiza un archivo de datos. $euid es el uid efectivo al que se aplica la regla de propiedad
     * (NULL = el real); las pruebas pasan 0 para comprobar la regla de root sin serlo.
     * Lanza RuntimeException ante un archivo ilegible, inseguro o mal formado.
     */
    public static function parseFile($path, $euid = NULL)
    {
        if (is_null($euid)) $euid = self::euid();
        // sin "@": quien llama puede tener un manejador de errores que convierte las advertencias en excepciones
        if (!is_file($path) || !is_readable($path)) throw new RuntimeException("cannot open platform data file $path");
        $fh = fopen($path, 'rb');
        if ($fh === FALSE) throw new RuntimeException("cannot open platform data file $path");
        try {
            $st = fstat($fh);
            if ($st === FALSE || ($st['mode'] & 0170000) != 0100000)
                throw new RuntimeException("platform data file $path is not a regular file");
            if ((int)$euid === 0) {
                if ($st['mode'] & 0022)
                    throw new RuntimeException("platform data file $path is group- or world-writable");
                if ($st['uid'] != 0)
                    throw new RuntimeException("platform data file $path is not owned by root");
            }
            $text = stream_get_contents($fh);
        } finally {
            fclose($fh);
        }
        if ($text === FALSE) throw new RuntimeException("cannot read platform data file $path");
        return self::parseText($text, $path);
    }

    /** Analiza el texto de un archivo de datos; $source lo nombra en los mensajes de error. */
    public static function parseText($text, $source = 'platform data')
    {
        $map = array();
        foreach (preg_split('/\n/', (string)$text) as $i => $line) {
            // un CR justo antes del salto de línea es el fin de línea (CRLF); cualquier otro CR es dato
            if (substr($line, -1) === "\r") $line = substr($line, 0, -1);
            $t = trim($line, " \t");
            if ($t === '' || $t[0] === '#') continue;
            $p = strpos($line, '=');
            if ($p === FALSE) throw new RuntimeException("$source:".($i + 1).": malformed line (no '=')");
            $k = trim(substr($line, 0, $p), " \t");
            $v = trim(substr($line, $p + 1), " \t");
            if (!preg_match(self::KEY_PATTERN, $k))
                throw new RuntimeException("$source:".($i + 1).": invalid key '$k'");
            if (array_key_exists($k, $map))
                throw new RuntimeException("$source:".($i + 1).": duplicate key '$k'");
            $map[$k] = $v;
        }
        return $map;
    }

    private static function overrides()
    {
        return (isset($GLOBALS['TLANIA_PLATFORM']) && is_array($GLOBALS['TLANIA_PLATFORM']))
            ? $GLOBALS['TLANIA_PLATFORM'] : array();
    }

    private static function dataFile()
    {
        return (isset($GLOBALS['TLANIA_PLATFORM_FILE']) && is_string($GLOBALS['TLANIA_PLATFORM_FILE'])
            && $GLOBALS['TLANIA_PLATFORM_FILE'] !== '')
            ? $GLOBALS['TLANIA_PLATFORM_FILE'] : self::DEFAULT_FILE;
    }

    private static function euid()
    {
        // sin posix se aplica la regla estricta (de root)
        return function_exists('posix_geteuid') ? posix_geteuid() : 0;
    }

    /** fileMap(), relanzando el error de archivo con el nombre de la clave que lo necesitó */
    private static function fileMapFor($key)
    {
        try {
            return self::fileMap();
        } catch (RuntimeException $e) {
            throw new RuntimeException("Tlania platform key '$key' cannot be read: ".$e->getMessage(), 0, $e);
        }
    }

    private static function fileMap()
    {
        $path = self::dataFile();
        clearstatcache(TRUE, $path);
        $st = is_file($path) ? stat($path) : FALSE;
        $sig = $st ? implode(':', array($st['dev'], $st['ino'], $st['size'], $st['mtime'], $st['mode'], $st['uid'])) : '';
        if ($sig !== '' && isset(self::$cache[$path]) && self::$cache[$path]['sig'] === $sig)
            return self::$cache[$path]['map'];
        $map = self::parseFile($path);
        self::$cache[$path] = array('sig' => $sig, 'map' => $map);
        return $map;
    }
}

}
