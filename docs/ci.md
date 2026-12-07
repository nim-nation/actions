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

- `deps/` keyed por el hash de `.nimble` (o `nimk.lock.nimble` en apps); `pnak.nif` no se usa.
- Toolchain cacheado por `setup-nimony`.

## Matriz

- `ubuntu-24.04` obligatorio.
- `ubuntu-24.04-arm` obligatorio (el stack se distribuye para arm64).
- `macos-15` para core; puede ser `continue-on-error` al inicio.
- Windows fuera de scope.

## Dependencias y srcDir

- `pnak` necesita `nifler` en el mismo `bin` para parsear `.nimble`;
  `setup-nimony` lo instala y lo prueba.
- No se commitea `pnak.nif`: un lock hace que `pnak fetch` pierda `srcDir`
  en `nimony.paths`. Los pins viven en `.nimble#<sha>`; las apps con `nimk`
  usan `nimk.lock.nimble`.
- Post-condición: si el manifiesto declara `srcDir`, `nimony.paths` debe
  contenerlo. El guard falla si falta.

## Guard standalone

`ci/check_standalone.sh`:

- falla si `nimony.paths` contiene `../`;
- falla si el manifiesto declara `srcDir` y `nimony.paths` no lo contiene;
- falla si hay `-p:../` en `ci/`, `run-tests.sh` o `examples/`;
- opcional: clonar en temp y correr tests sin hermanos.

## Protección

- `ci` verde en `main`.
- Sin force-push.
- Tags solo desde `main` verde y con clean-clone.