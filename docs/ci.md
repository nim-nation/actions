# CI de Nimony

Las acciones de este repo son todo lo que se comparte: `setup-nimony`
instala la toolchain desde el source de `nim-lang/nimony` y `fetch-deps`
añade las guardas standalone y `pnak fetch`. Cada repositorio escribe su
propio `.github/workflows/ci.yml` con sus stages; aquí no hay workflow
reusable.

## Contrato de un job

- checkout del repo **solo** (nunca hermanos);
- `pnak fetch` llena `deps/`;
- el job corre los scripts del repo (`ci/check.sh`, `run-tests.sh`,
  `ci/integration.sh`, ...).

## El `ref` de Nimony: HEAD o SHA

`setup-nimony` acepta cualquier ref: si no es un SHA de 40 hex, lo resuelve
con `git ls-remote` y la cache se keya por el SHA resuelto.

- **Repos nim-nation: `master`.** Trackean el HEAD de `nim-lang/nimony` a
  propósito: Nimony está bajo construcción y si upstream rompe algo, el CI lo
  muestra ese día. `NIMONY_REF` (variable de org/repo) es el freno de
  emergencia: se le pone el último SHA bueno sin editar 20 YAMLs.
- **Proyectos downstream: pinnear un SHA.** Trackear `master` en un proyecto
  ajeno es heredar cada ruptura upstream sin el contexto para diagnosticarla.

`ref` no tiene default evaluable (los defaults de inputs son literales): se
pasa en `with: ref` o se exporta `NIMONY_REF` en el entorno del workflow.

## Manifiestos: `pre-fetch-cmd`

Un paquete puede commitear solo `<pkg>.nimk`: `fetch-deps` acepta
`pre-fetch-cmd` para renderizar el `<pkg>.nimble` que pnak lee, antes de la
cache key y del fetch (un `nimk` compilado todavía no existe en ese punto).
Ejemplo (`nimk`):

```yaml
- uses: nim-nation/actions/fetch-deps@v1
  with:
    pre-fetch-cmd: ci/bootstrap-nimble.sh
```

## Cache

- `deps/`: hash de los manifiestos (`.nimble`, `nimk.lock.nimble`);
  `pnak.nif` no se usa (ver `standalone.md`).
- Toolchain: la cachea `setup-nimony`, keyed por SHA resuelto.
- La stdlib cache de Nimony no se cachea: una sola key crece de 20 MB a
  957 MB.

## Guard standalone

Lo aplica la acción compuesta `fetch-deps` antes de `pnak fetch`:

- ejecuta `ci/check_standalone.sh` si el repo lo trae;
- si no, falla si `nimony.paths` contiene `../` cometidos;
- falla si hay `-p:../` en `ci/*.sh`, `run-tests.sh` o `examples/*.nim`.

Después de `pnak fetch`:

- avisa si `nimony.paths` aún no tiene bloque de pnak (migración pendiente);
- falla si el bloque existe y `pnak fetch` lo reescribe respecto del commit;
- falla si el manifiesto declara `srcDir` y `nimony.paths` no lo contiene.

## Dependencias y srcDir

- `pnak` necesita `nifler` en el mismo `bin` para parsear `.nimble`;
  `setup-nimony` lo instala y lo prueba.
- No se commitea `pnak.nif`: `pnak fetch` desde un lock pierde el `srcDir`
  del root en `nimony.paths` (bug upstream, ver
  `plans/07-pnak-srcdir-upstream.md` del repo raíz del stack). Los pins
  viven en `.nimble` como `URL#v<tag>` / `URL#<sha>`; las apps con `nimk`
  usan `nimk.lock.nimble`.
