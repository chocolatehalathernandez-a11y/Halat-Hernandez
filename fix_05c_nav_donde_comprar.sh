#!/bin/bash
set -e
FILE="index.html"
BACKUP="index.html.bak.nav_donde_comprar.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

PY=python3
command -v python3 >/dev/null 2>&1 || PY=python

$PY << 'PYEND'
import re

FILE = "index.html"
c = open(FILE, encoding="utf-8").read()
orig = c

# ── 1. FIX backslashes en desktop nav (si existen) ───────────────
BUGGY = "goTo(\\'donde-comprar\\')"   # backslash literal + quote
CLEAN = "goTo('donde-comprar')"
if BUGGY in c:
    n_bug = c.count(BUGGY)
    c = c.replace(BUGGY, CLEAN)
    print(f"  ✅ backslashes corregidos ({n_bug} ocurrencia(s))")
else:
    print("  ℹ️  no había backslashes")

# ── 2. Verificar si desktop nav tiene el link ────────────────────
has_desktop = CLEAN in c
print(f"  {'✅' if has_desktop else '❌'} desktop nav {'con' if has_desktop else 'sin'} link")

# ── 3. Si falta desktop, añadirlo con lambda (no más escaping) ───
if not has_desktop:
    pat = re.compile(
        r'(<li><a onclick="goTo\(\'empresas\'\)">Empresas</a></li>\s*)(<li><a onclick="goTo\(\'contacto\'\)">)'
    )
    def repl_desktop(m):
        return (
            m.group(1)
            + '<li><a onclick="goTo(' + chr(39) + 'donde-comprar' + chr(39) + ')">Dónde comprar</a></li>\n        '
            + m.group(2)
        )
    c, n = pat.subn(repl_desktop, c, count=1)
    if n:
        print("  ✅ desktop nav añadido")
    else:
        print("  ❌ desktop nav patrón NO encontró → revisar HTML a mano")

# ── 4. Contar y añadir mobile si falta ───────────────────────────
count_now = c.count(CLEAN)
if count_now == 1:
    pat = re.compile(
        r'(<a onclick="goTo\(\'empresas\'\)">Empresas</a>\s*)(<a onclick="goTo\(\'contacto\'\)">)'
    )
    def repl_mobile(m):
        return (
            m.group(1)
            + '<a onclick="goTo(' + chr(39) + 'donde-comprar' + chr(39) + ')">Dónde comprar</a>\n    '
            + m.group(2)
        )
    c, n = pat.subn(repl_mobile, c, count=1)
    if n:
        print("  ✅ mobile nav añadido")
    else:
        print("  ⚠️  mobile nav patrón NO encontró (¿existe div.mobile-menu?)")
elif count_now >= 2:
    print("  ℹ️  desktop + mobile ya presentes")
else:
    print("  ⚠️  count inesperado:", count_now)

if c != orig:
    open(FILE, "w", encoding="utf-8").write(c)
    print("  💾 index.html escrito")
else:
    print("  ℹ️  sin cambios (idempotente)")
PYEND

echo ""
echo "🔍 Verificación (todos con -i, case-insensitive):"
echo -n "  Links a #donde-comprar en nav: "
grep -o "goTo('donde-comprar')" index.html | wc -l
echo -n "  Backslashes residuales (debe ser 0): "
grep -c "goTo(\\\\'donde-comprar\\\\')" index.html || echo "0"
echo -n "  Sección #donde-comprar: "
grep -ci 'id="donde-comprar"' index.html
echo -n "  Mobile menu presente: "
grep -ci 'mobileMenu' index.html

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
