---
updated: 2026-12-30
resumen: develop y production, protección y releases automáticos sin commits.
---
# ADR-002: ramas y versionado
- `develop` es la rama por defecto y de trabajo. `production` es la que se instala.
- `production` solo cambia por PR con el check `gitleaks` en verde, también para administradores. No pide aprobaciones: hay un solo mantenedor y nadie puede aprobar su propio PR.
- Merge normal, sin squash: el release lee el tipo de cada commit.
- Cada push a `production` crea un tag, y solo ahí. Versión semver desde el último tag: `feat` → minor, `!` o `BREAKING CHANGE` → major, cualquier otro commit → patch. Primera versión: `v0.1.0`.
- No hay CHANGELOG.md; las notas viven en GitHub Releases. Porqué: un release que hace commits necesitaría saltarse la protección de `production`.
- Actions: solo `actions/checkout` y `gh`; gitleaks se baja con versión fija y checksum.
