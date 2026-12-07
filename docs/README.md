# Docs

Shared contracts for the nim-nation Nimony stack. They describe what every
package and every CI job can assume, not how a single package is written.

| Doc | Contents |
|---|---|
| [`standalone.md`](standalone.md) | The standalone repo contract: `deps/`, `pnak fetch`, no `../`. |
| [`ci.md`](ci.md) | `nimony-ci` stages, matrix, standalone guard, protection rules. |
| [`dependencies-audit.md`](dependencies-audit.md) | Imports vs `requires` in the packages, 2026-12-06. |
| [`adr/0001-pnak-first.md`](adr/0001-pnak-first.md) | Why pnak is the fetcher and Nimble is not. |

The action itself is documented in [`../setup-nimony/README.md`](../setup-nimony/README.md).