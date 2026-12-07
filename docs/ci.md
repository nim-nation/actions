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

### pre-fetch

- `pre-fetch-cmd` si el caller lo pasa (por defecto, nada).
- Corre **antes** de calcular la key del cache de `deps/` y antes de
  `pnak fetch`.
- Paquetes cuyo manifiesto fuente es `<pkg>.nimk` (solo se commitea el `.nimk`)
  renderizan ahí el `<pkg>.nimble` que pnak lee: todavía no existe un `nimk`
  compilado para correr `nimk nimble`. Ejemplo: `nimk` usa
  `ci/bootstrap-nimble.sh`.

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

- El workflow reusable no tiene triggers propios: el caller decide cuándo
  (`workflow_dispatch` o label `bench` en su workflow) y pasa `bench: true`.
- `stratus`: `ONLY=stratus RUNS=3 ./benchmarks/run.sh`.
- `jot`: bench manual.
- No fallar por variación; subir TSV.

## Cache

- `deps/` keyed por el hash de los manifiestos (`.nimble`, o `nimk.lock.nimble`
  en apps); `pnak.nif` no se usa.
- Toolchain cacheado por `setup-nimony`.
- El job clean-clone no usa ninguna de las dos: clona y resuelve desde cero.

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

Antes de `pnak fetch`, el workflow ejecuta `ci/check_standalone.sh` si el repo
lo trae; si no, aplica el guard inline:

- falla si `nimony.paths` contiene `../`;
- falla si hay `-p:../` en `ci/`, `run-tests.sh` o `examples/`.

Después de `pnak fetch`:

- avisa si `nimony.paths` aún no tiene bloque de pnak (migración pendiente);
- falla si el bloque existe y `pnak fetch` lo reescribe respecto al commit;
- falla si el manifiesto declara `srcDir` y `nimony.paths` no lo contiene.

El job clean-clone clona en un directorio vacío y repite todo sin hermanos;
también corre `pre-fetch-cmd` antes de `pnak fetch`, así un paquete que solo
commitea `<pkg>.nimk` resuelve igual.

## Protección

- `ci` verde en `main`.
- Sin force-push.
- Tags solo desde `main` verde y con clean-clone.