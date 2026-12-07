# ADR 0001 — pnak first, Nimble no

## Estado

Aceptado, 2026-12-06.

## Contexto

Los 17 paquetes de nim-nation son Nimony-only y hoy dependen de un layout de repos hermanos (`../vessel/src`, `../jot/src`). Eso impide que cada repo viva solo y bloquea Nimkeep.

Se evaluaron Nimble y pnak como fetchers.

## Evidencia

Nimble `--depsOnly` local (`-l`):

- `tide` (leaf) se instala en `nimbledeps/pkgs2/...`.
- `stratus` falla:
  ```text
  Package vessel@>= 0.1.0 not found.
  Package jot@>= 0.1.0 not found.
  Dependency resolution failed.
  ```
- Nimble solo resuelve contra `packages.json`; los paquetes de nim-nation no están ahí.
- Usa Nim 2.4.2 y no genera paths de Nimony.

pnak `fetch`:

```text
# >>> pnak begin (managed block — do not edit) <<<
src
deps/jot/src
deps/stratus/src
deps/vessel/src
# <<< pnak end >>>
```

- Clona en `deps/` dentro del repo.
- Escribe `nimony.paths` sin `../`.
- Acepta `pnak.nif` como lock, pero hoy pierde `srcDir` al regenerar `nimony.paths` (ver Consecuencias).

## Decisión

1. pnak es el fetcher/instalador de Nimony.
2. Cada repo usa `deps/` y paths `deps/<name>/src`.
3. Hasta que exista Nimkeep, `.nimble` declara deps con URL + tag/commit.
4. Los pins reproducibles viven en `.nimble` como `URL#<sha>`. `pnak.nif` no se commitea hasta que conserve `srcDir`; las apps con `nimk` usan `nimk.lock.nimble`.
5. Nimble no se usa para el stack; solo si un paquete es Nim 2-compatible.
6. `nimk` será un cliente pnak-first: escribe `nimk.lock.nimble`, pnak instala.

## Consecuencias

- Los paquetes dejan de necesitar hermanos.
- Hay que migrar 17 `.nimble`, `nimony.paths`, scripts y docs.
- pnak sigue siendo dependencia del toolchain de Nimony.
- Un `pnak` custom index es nice to have; el fallback es `nimk.lock.nimble` generado por `nimk`.
- `pnak.nif` no se commitea por ahora: `parsePnakNif` no lee `srcDir` y `pnak fetch` deja `nimony.paths` sin `src`. Follow-up upstream: conservar el `srcDir` del `.nimble` vecino o añadir `(srcDir …)` al lock.
- Nimble no es camino soportado para Nimony-only.