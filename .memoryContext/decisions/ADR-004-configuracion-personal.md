---
updated: 2026-12-30
resumen: Lo personal vive en dos archivos ignorados por git.
---
# ADR-004: configuración personal
- `RULES.local.md`: reglas propias; se agrega después de `RULES.md` en todos los agentes.
- `config.local.psd1`: opciones de la sincronización (`Agentes`, `QuitarAtribucionIA`). El ejemplo que se sube es `config.local.example.psd1`.
- Ambos están en `.gitignore`. Porqué: el repo es público y las preferencias de una persona no deben imponerse a quien lo instale.
- `QuitarAtribucionIA` es opcional y apagada por defecto. Volver a `$false` no restaura la clave `attribution`.
