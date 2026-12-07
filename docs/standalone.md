# Repos standalone

Cada paquete de nim-nation debe poder clonarse solo, resolver sus dependencias y correr sus tests sin ningún repo hermano.

## Contrato

```text
repo/
  src/
  <name>.nimble        # deps con URL + tag/commit (temporal)
  nimony.paths         # src + deps/<name>/src (bloque de pnak)
  pnak.nif             # opcional: lock de URLs + commits
  deps/                # gitignored
  ci/check_standalone.sh
```

- `deps/` nunca se commitea.
- `nimony.paths` no contiene `../`.
- `.nimble` declara todas las dependencias; mientras no exista Nimkeep, con URL.
- `pnak` es el fetcher; Nimble no resuelve este stack.

## Flujo local

```sh
pnak fetch
nimony c -r tests/test_foo.nim
```

## Clean-clone test

```sh
TMP=$(mktemp -d)
git clone https://github.com/nim-nation/<pkg> "$TMP/<pkg>"
cd "$TMP/<pkg>"
pnak fetch
./ci/check.sh
```

Sin hermanos. Sin `../`. Sin `NIMONY_PATHS` manual.

## Reglas de migración

1. Buscar `../` en `nimony.paths`, scripts, ejemplos y docs.
2. Agregar `deps/` a `.gitignore`.
3. Pasar deps de `.nimble` a URL + tag/commit.
4. Correr `pnak fetch`; commitear el bloque de `nimony.paths`.
5. Quitar `-p:../...` de scripts.
6. Agregar `ci/check_standalone.sh` + job clean-clone.
7. Documentar en el README/AGENTS del paquete.

## Root AGENTS

La raíz del stack debe dejar de decir “packages are sibling git repos” como layout de build. Debe decir:

- repos independientes;
- `pnak fetch` llena `deps/`;
- prohibido `../` en paths commiteados;
- CI valida standalone.

## Referencias

- Plan 02 (pre-Nimkeep, fuera de este repo): repos standalone.
- ADR 0001: `adr/0001-pnak-first.md`.