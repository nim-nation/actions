# Auditoría de dependencias — 2026-12-06

Imports contra `requires` en los 17 paquetes. Corregir antes de tagear.

| Paquete | Falta declarar |
|---|---|
| stratus | `glyph >= 0.1.0` (importa glyph) |
| helm | `jot >= 0.1.0` (importa jot) |
| pulse | `stratus`, `vessel`, `jot`, `glyph`; además `requires "nim >= 0.6.5"` |
| tome | `lattice >= 0.1.0` (importa lattice) |
| yurt | `lattice >= 0.1.0` (importa lattice) |

## Verificación

```sh
cd <pkg>
pnak fetch
nimony check src/<pkg>.nim
```

Si `pnak fetch` no resuelve una dep, no la ignores: el paquete no es standalone.

## Nota

`breeze` declara todas sus deps directas; `stratus`/`helm`/`pulse`/`tome`/`yurt` no.