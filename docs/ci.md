# CI de paquetes

Workflow reusable: `nim-nation/actions/.github/workflows/nimony-ci.yml@v1`.

## Contrato

- checkout del repo **solo** (nunca hermanos);
- `pnak fetch` llena `deps/`;
- **jobs separados** `check`, `test`, `build`, `clean clone`
  (+ `integration` solo si el caller pasa `integration-cmd`, `bench` solo
  si pasa `bench: true`): cada stage es un status check propio y falla de
  forma aislada. Encadenados como pipeline: `test` necesita `check`,
  `build` e `integration` necesitan `test`, `bench` necesita `build`;
  `clean clone` queda independiente a propósito;
- benchmark nunca en PRs: solo `workflow_dispatch` del caller.

Cada job es autocontenido: checkout + `fetch-deps` (setup-nimony, guard
standalone, pre-fetch, cache de `deps/`, `pnak fetch`, guardas de
`nimony.paths`) + su stage. El job clean-clone no usa checkout ni caches:
clona el repo público en un directorio vacío y repite check/test.

## Stages y scripts locales

La regla de clasificación en cada paquete:

- **check** (`check-cmd`, default `ci/check.sh`): compila y verifica
  invariantes (layering, pureza, closures, ejemplos que solo compilan).
  **No ejecuta suites de tests.** Gate local: `./ci/check.sh && ./run-tests.sh`.
- **test** (`test-cmd`, default `run-tests.sh`): ejecuta la suite del
  paquete (y cualquier smoke que ejecute ejemplos).
- **integration** (`integration-cmd`, default vacío = job apagado):
  servidores reales, puertos, curl. Ej. stratus (`ci/integration.sh`
  envuelve sus 4 scripts de `tests/`), anchor/helm, pulse.
- **build** (`build-cmd`): produce binarios release. Autodetect si está
  vacío: `examples/*.nim`, o el primer `tests/test_*.nim`. Los paquetes
  con ejemplos en `examples/*/main.nim` pasan un script propio que recibe
  `BUILD_OUT` (directorio de artefactos). En Linux x64 el job además
  compila un binario con `nimony n` y exige que sea estático. Los binarios
  se suben como artefacto (retención 7 días); los paquetes no publican
  releases con ellos.
- **bench** (`bench-cmd`, default `benchmarks/run.sh`): solo manual.

## El `ref` de Nimony: HEAD o SHA

`setup-nimony` acepta cualquier ref: si no es un SHA de 40 hex, lo resuelve
con `git ls-remote` y la cache se keya por el SHA resuelto.

- **Repos nim-nation: `master`.** Trackean el HEAD de `nim-lang/nimony`
  a propósito: Nimony está bajo construcción y si upstream rompe algo, el
  CI de los 18 lo muestra ese día, no meses después. La llamada típica es
  `ref: ${{ vars.NIMONY_REF || 'master' }}`: la variable de org/repo,
  cuando está seteada, actúa de **freno de emergencia** (se le pone el
  último SHA bueno sin editar 18 YAMLs); cuando falta o está vacía, manda
  `master`. Requiere que el default sea literal: los defaults de
  `workflow_call` no evalúan expresiones.
- **Proyectos downstream: pinnear un SHA.** Copiar el caller de
  `examples/consumer-ci.yml` y pinnear el commit con el que dieron verde.
  Trackear `master` en un proyecto ajeno es heredar cada ruptura upstream
  sin el contexto para diagnosticarla.

## Cache

- `deps/` keyed por el hash de los manifiestos (`.nimble`,
  `nimk.lock.nimble`); `pnak.nif` no se usa (ver abajo).
- Toolchain cacheado por `setup-nimony`, keyed por SHA resuelto.
- Cada job restaura ambas; el clean-clone no usa ninguna.

## Matriz

- Default: `["ubuntu-24.04"]` (Linux x64).
- Segunda pasada por repo: añadir `ubuntu-24.04-arm` y, para paquetes
  core, `macos-15` en el input `os` (JSON array). Sin tocar el reusable.
- Windows fuera de scope.

## Dependencias y srcDir

- `pnak` necesita `nifler` en el mismo `bin` para parsear `.nimble`;
  `setup-nimony` lo instala y lo prueba.
- No se commitea `pnak.nif`: `pnak fetch` desde un lock pierde el `srcDir`
  del root en `nimony.paths` (bug upstream verificado; borrador de issue
  en `plans/07-pnak-srcdir-upstream.md` del repo raíz del stack). Los pins
  viven en `.nimble` como `URL#v<tag>` / `URL#<sha>`; las apps con `nimk`
  usan `nimk.lock.nimble`.
- Post-condición: si el manifiesto declara `srcDir`, `nimony.paths` debe
  contenerlo. El guard de `fetch-deps` falla si falta.

## Guard standalone

Lo aplica la acción compuesta `fetch-deps` antes de `pnak fetch`:

- ejecuta `ci/check_standalone.sh` si el repo lo trae;
- si no, falla si `nimony.paths` contiene `../` cometidos;
- falla si hay `-p:../` en `ci/*.sh`, `run-tests.sh` o `examples/*.nim`.

Después de `pnak fetch`:

- avisa si `nimony.paths` aún no tiene bloque de pnak (migración pendiente);
- falla si el bloque existe y `pnak fetch` lo reescribe respecto del commit;
- falla si el manifiesto declara `srcDir` y `nimony.paths` no lo contiene.

## Protección de rama

- Requerir verdes: `check`, `test`, `build`, `clean clone`
  (+ `integration` en los paquetes que lo activan), todos sufijados por la
  plataforma de la matriz, p.ej. `check (ubuntu-24.04)`.
- Sin force-push a `main`.
- Tags solo desde `main` verde y con clean-clone.