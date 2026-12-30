---
name: bypp-memo
description: Guarda en la memoria del proyecto (.memoryContext) una decisión, hallazgo o contexto de esta sesión y actualiza el índice. Usar SOLO cuando el usuario escriba /bypp-memo o lo pida explícitamente.
disable-model-invocation: true
argument-hint: "[qué guardar, opcional]"
---

# /bypp-memo — guardar en la memoria del proyecto

Lo que el usuario quiere guardar: $ARGUMENTS
(Si viene vacío o no hay argumentos, identifica en esta sesión las decisiones, hallazgos o reglas que valga la pena conservar y propónlos en una lista corta antes de escribir.)

## Pasos

1. Verifica que exista `.memoryContext/INDEX.md` en la raíz del repo. Si no existe, pide correr `/bypp-memo-init` primero y detente.
2. Lee `INDEX.md` y decide el destino:
   - Si ya hay un archivo del tema, actualízalo ahí.
   - Decisión de arquitectura o diseño: `decisions/ADR-NNN-titulo-corto.md` (siguiente número libre).
   - Módulo, reporte o componente: `modules/<nombre>.md`.
   - Duda sin resolver: `open-questions.md`.
3. Escribe conciso:
   - Frontmatter con `updated: <fecha de hoy>` y `resumen:` (una línea).
   - Viñetas cortas: hechos, decisiones y su porqué; nada que se pueda volver a obtener leyendo el código.
   - Si contradice algo existente, CORRIGE la línea anterior (deja "antes: X" si la historia importa). No dupliques.
4. Actualiza `INDEX.md` con una línea por archivo:
   `- ruta/archivo.md — qué contiene — cuándo leerlo`
   Mantén el índice por debajo de ~60 líneas; si crece, agrupa por secciones.
5. Responde en una sola línea qué archivo(s) cambiaste.

## No guardes
- Contraseñas, cadenas de conexión, tokens o llaves. Escribe solo "ver variable de entorno X".
- Estado temporal de la tarea ("voy en el paso 3").
