# CI de paquetes

Workflow reusable: `nim-nation/actions/.github/workflows/nimony-ci.yml@v1`.

## Contrato

- checkout del repo **solo**;
- `pnak fetch` llena `deps/`;
- `check`, `test`, `build`;
- benchmark solo manual;
- job clean-clone.

No se checkoutean repos hermanos. No se usan `../` paths.

## Stages

### check

- `ci/check.sh` si existe.
- Si no, `nimony check` de `src/`.

### test

- `run-tests.sh` si existe.
- Si `ci/check.sh` ya corre tests, no duplicar.

### build

- Compilar `examples/*.nim` en release.
- Si no hay examples, compilar tests en release.

### benchmark

- Solo `workflow_dispatch` o label `bench`.
- `stratus`: `ONLY=stratus RUNS=3 ./benchmarks/run.sh`.
- `jot`: bench manual.
- No fallar por variación; subir TSV.

## Cache

- `deps/` keyed por `pnak.nif` o hash de `.nimble`.
- Toolchain cacheado por `setup-nimony`.

## Matriz

- `ubuntu-24.04` obligatorio.
- `macos-15` para core; puede ser `continue-on-error` al inicio.

## Guard standalone

`ci/check_standalone.sh`:

- falla si `nimony.paths` contiene `../`;
- falla si hay `-p:../` en `ci/`, `run-tests.sh` o `examples/`;
- opcional: clonar en temp y correr tests sin hermanos.

## Protección

- `ci` verde en `main`.
- Sin force-push.
- Tags solo desde `main` verde y con clean-clone.