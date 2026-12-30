#!/usr/bin/env bash
# Calcula la siguiente version semver con Conventional Commits desde el ultimo tag v*.
# Cada push a production publica una version. Escribe version=vX.Y.Z en $GITHUB_OUTPUT y las notas en notas.md.
#   feat -> minor, "!" o BREAKING CHANGE -> major, cualquier otro commit -> patch; sin tags previos -> v0.1.0
#   version= queda vacio solo si el commit ya tiene tag (por ejemplo, al repetir el workflow).
set -euo pipefail

out="${GITHUB_OUTPUT:-/dev/stdout}"
last="$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true)"
range="${last:+$last..}HEAD"

if [[ -n "$last" && "$(git rev-parse "$last^{commit}")" == "$(git rev-parse HEAD)" ]]; then
  echo "Este commit ya tiene el tag $last: no se crea otro."
  echo "version=" >> "$out"
  exit 0
fi

breaking=""; feat=""; fix=""; other=""
while IFS= read -r hash; do
  subject="$(git log -1 --format=%s "$hash")"
  body="$(git log -1 --format=%b "$hash")"
  short="${hash:0:7}"
  if [[ "$subject" =~ ^([a-z]+)(\([^\)]*\))?(!)?:\ (.+)$ ]]; then
    type="${BASH_REMATCH[1]}"; bang="${BASH_REMATCH[3]}"; text="${BASH_REMATCH[4]}"
  else
    type=""; bang=""; text="$subject"
  fi
  line="- $text ($short)"$'\n'
  if [[ -n "$bang" ]] || grep -qE '^BREAKING[ -]CHANGE:' <<<"$body"; then breaking+="$line"
  elif [[ "$type" == feat ]]; then feat+="$line"
  elif [[ "$type" == fix ]]; then fix+="$line"
  else other+="$line"; fi
done < <(git log --no-merges --format=%H "$range")

if [[ -z "$last" ]]; then
  version="v0.1.0"
else
  IFS=. read -r major minor patch <<<"${last#v}"
  if   [[ -n "$breaking" ]]; then version="v$((major + 1)).0.0"
  elif [[ -n "$feat" ]];     then version="v$major.$((minor + 1)).0"
  else                            version="v$major.$minor.$((patch + 1))"
  fi
fi

{
  if [[ -n "$breaking" ]]; then printf '## Cambios incompatibles\n%s\n' "$breaking"; fi
  if [[ -n "$feat" ]];     then printf '## Novedades\n%s\n' "$feat"; fi
  if [[ -n "$fix" ]];      then printf '## Correcciones\n%s\n' "$fix"; fi
  if [[ -n "$other" ]];    then printf '## Otros\n%s\n' "$other"; fi
  if [[ -z "$breaking$feat$fix$other" ]]; then echo "Sin commits nuevos."; fi
} > notas.md

echo "version=$version" >> "$out"
echo "Version: $version (anterior: ${last:-ninguna})"
