# Repos standalone

Cada paquete de nim-nation debe poder clonarse solo, resolver sus dependencias y correr sus tests sin ningún repo hermano.

## Contrato

```text
repo/
  src/
  <name>.nimble        # deps con URL + tag/commit (temporal)
  nimony.paths         # src + deps/<name>/src (bloque de pnak)
  pnak.nif             # no commitear por ahora: pnak fetch pierde srcDir
  deps/                # gitignored
  ci/check_standalone.sh
```

- `deps/` nunca se commitea.
- `nimony.paths` no contiene `../`.
- `.nimble` declara todas las dependencias; mientras no exista Nimkeep, con URL.
- `pnak` es el fetcher; Nimble no resuelve este stack.
- `pnak` parsea `.nimble` con `nifler`, que debe estar en el mismo `bin`.
- No se commitea `pnak.nif`: `pnak fetch` desde un lock pierde `srcDir` en `nimony.paths`. Los pins van en `.nimble#<sha>`; las apps con `nimk` usan `nimk.lock.nimble`.

## Flujo local

```sh
pnak fetch
grep -qx 'src' nimony.paths   # el bloque debe conservar el srcDir del root
nimony c -r tests/test_foo.nim
```

## Clean-clone test

```sh
TMP=$(mktemp -d)
git clone https://github.com/nim-nation/<pkg> "$TMP/<pkg>"
cd "$TMP/<pkg>"
pnak fetch
grep -qx 'src' nimony.paths
./ci/check.sh
```

Sin hermanos. Sin `../`. Sin `NIMONY_PATHS` manual. El bloque de pnak debe
conservar el `srcDir` del root.

## Reglas de migración

1. Buscar `../` en `nimony.paths`, scripts, ejemplos y docs.
2. Agregar `deps/` a `.gitignore`.
3. Pasar deps de `.nimble` a URL + tag/commit (o `#<sha>`).
4. Correr `pnak fetch`; commitear el bloque de `nimony.paths`.
5. Quitar `-p:../...` de scripts.
6. No commitear `pnak.nif` hasta que pnak conserve `srcDir`.
7. Agregar `ci/check_standalone.sh` + job clean-clone.
8. Documentar en el README/AGENTS del paquete.

## Root AGENTS

La raíz del stack debe dejar de decir “packages are sibling git repos” como layout de build. Debe decir:

- repos independientes;
- `pnak fetch` llena `deps/`;
- prohibido `../` en paths commiteados;
- CI valida standalone.

## Referencias

- Plan 02 (pre-Nimkeep, fuera de este repo): repos standalone.
- ADR 0001: `adr/0001-pnak-first.md`.