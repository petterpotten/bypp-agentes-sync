# Referencias por stack

Lee "Detección", "Reglas comunes" y solo las secciones de los stacks detectados. "Versiones publicadas", solo si hace falta.
Aquí no se guardan versiones ni fechas de soporte porque caducan: consúltalas en los enlaces.

## Detección

| Stack | Archivos | Sección |
|---|---|---|
| PHP / Laravel | `composer.json`, `composer.lock`, `artisan` | PHP |
| JavaScript / Vue / React / Node | `package.json`, `package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `.nvmrc` | JavaScript |
| .NET | `*.sln`, `*.slnx`, `*.csproj`, `packages.config`, `Directory.Packages.props`, `global.json` | .NET |
| Python | `requirements*.txt`, `pyproject.toml`, `poetry.lock`, `uv.lock`, `Pipfile.lock` | Python |
| Java / Kotlin | `pom.xml`, `build.gradle`, `build.gradle.kts`, `gradle.lockfile`, `libs.versions.toml` | Java |
| Go | `go.mod`, `go.sum` | Go |
| Rust | `Cargo.toml`, `Cargo.lock` | Rust |
| Ruby | `Gemfile`, `Gemfile.lock` | Ruby |
| Otro | cualquier otro manifiesto o lockfile | Otros |

## Reglas comunes
- "Simular" y "Aplicar" son para escribir los comandos en el informe. `/bypp-deps-info` no los ejecuta; `/bypp-deps` sí, con aprobación.
- Si una sección no trae "Simular", la herramienta no lo permite o no está verificado: dilo.
- No dejes que una herramienta descargue otra versión de sí misma. Si el proyecto fija un gestor o SDK que no está instalado, es "no verificado".
- Usa la salida JSON cuando exista: trae datos que la tabla omite.

## Versiones publicadas
Solo para deducir la versión que corrige un aviso. Envía el nombre del paquete al registro. Descarta alfas, betas, RC y versiones retiradas.
- PHP: `composer show <paquete> --available --no-plugins --format=json`
- npm: `npm view <paquete> versions --json` ([documentación](https://docs.npmjs.com/cli/v11/commands/npm-view/))
- .NET: `dotnet package search <paquete> --exact-match` ([documentación](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-package-search))
- Python: `python -m pip index versions <paquete>` ([documentación](https://pip.pypa.io/en/stable/cli/pip_index/))
- Go: `go list -m -versions <módulo>`
- Otros: la página del paquete en su registro oficial, con el enlace en el informe.

## PHP
- Vulnerabilidades y abandonados: `composer audit --locked --no-plugins --format=json`
- Versiones nuevas: `composer outdated --direct --locked --no-plugins --format=json`. Sin `--locked` lee `vendor/`, que puede faltar o no coincidir.
- Producción o desarrollo: `packages` o `packages-dev` en `composer.lock`.
- Simular: `composer update <paquete> --with <paquete>:<versión> --dry-run`. Sin `--with`, si no puede llegar a esa versión responde "Nothing to modify" y termina sin error.
- Aplicar: el mismo comando sin `--dry-run`. Versión mayor: `composer require <paquete>:^<versión>` (con `--dev` si es de desarrollo), que también acepta `--dry-run`.
- Empieza sin `--with-dependencies`. Solo si no se puede resolver, repite la simulación con `--with-dependencies --minimal-changes` y explica qué paquetes agrega y cuál los exige. `--with-all-dependencies` puede cambiar también dependencias directas: último recurso, con aviso.
- Scripts: revisa `pre-update-cmd`, `post-update-cmd`, `post-autoload-dump` y los demás eventos. `--no-scripts` los omite todos: indica cuáles hay que correr después (en Laravel, normalmente `php artisan package:discover`).
- Documentación: [Composer](https://getcomposer.org/doc/03-cli.md)
- Soporte: [PHP](https://www.php.net/supported-versions.php) · [Laravel](https://laravel.com/docs/releases)

## JavaScript
Usa el gestor que indica el lockfile.
- **npm**: `npm audit --package-lock-only --json` y `npm outdated --json`. `outdated` compara contra `node_modules`: toma la versión actual del lockfile.
- **pnpm**: `pnpm audit --json` y `pnpm outdated --format json`
- **Yarn 1**: `yarn audit --json` y `yarn outdated`. El código de salida de `audit` es la suma de las severidades encontradas.
- **Yarn 2 o posterior**: `yarn npm audit --all --recursive --json`. No trae `outdated`: marca las versiones nuevas como "no verificado".
- Producción o desarrollo: `"dev": true` en `package-lock.json`; en los demás, repite la auditoría solo de producción.
- Simular (npm): copia `package.json`, `package-lock.json` y `.npmrc` a una carpeta temporal fuera del repo, ejecuta ahí el comando de aplicar con `--package-lock-only --ignore-scripts` y compara los dos lockfiles. `.npmrc` puede contener tokens: cópialo sin leerlo y nunca muestres su contenido. Borra la carpeta temporal siempre, aunque la simulación falle, y comprueba que ya no existe. Con workspaces o dependencias `file:`, la copia no basta: dilo.
- No uses `--dry-run` en el proyecto: en npm 11.12.1 altera `node_modules/.package-lock.json`, y la instalación siguiente cambia el lockfile pero deja `node_modules` en la versión vieja. Si ya se usó, corre `npm ci`.
- Scripts: `--ignore-scripts` omite también los de los paquetes; alguno puede necesitar `npm rebuild <paquete>` después.
- Aplicar (npm): directa, `npm install <paquete>@<versión>` (con `-D` si es de desarrollo); transitiva, `npm update <paquete>`. No uses `npm audit fix`.
- Documentación: [npm audit](https://docs.npmjs.com/cli/v11/commands/npm-audit/) · [npm outdated](https://docs.npmjs.com/cli/v11/commands/npm-outdated/) · [pnpm audit](https://pnpm.io/cli/audit) · [pnpm outdated](https://pnpm.io/cli/outdated) · [Yarn 1 audit](https://classic.yarnpkg.com/en/docs/cli/audit) · [Yarn 1 outdated](https://classic.yarnpkg.com/en/docs/cli/outdated) · [Yarn npm audit](https://yarnpkg.com/cli/npm/audit)
- Soporte: [Node](https://nodejs.org/en/about/previous-releases) · [Vue](https://vuejs.org/about/releases) · [React](https://react.dev/versions). Las páginas de Vue y React no traen una tabla con fechas de fin de soporte: informa lo que digan y no deduzcas fechas.

## .NET
Requiere el proyecto ya restaurado (`obj/project.assets.json`). Son tres ejecuciones separadas:
- SDK 9 o anterior: `dotnet list <ruta> package --vulnerable --include-transitive`, `--deprecated` y `--outdated`.
- SDK 10 o posterior: las mismas, siempre con `--no-restore`, porque restaura por defecto.
- El SDK activo es el de `dotnet --version` en la carpeta del proyecto (depende de `global.json`).
- `packages.config` no es compatible con estos comandos: usa `osv-scanner` o "no verificado".
- Aplicar: `dotnet add <proyecto> package <paquete> --version <versión>`. Con `Directory.Packages.props`, la versión se cambia en ese archivo.
- Documentación: [dotnet package list](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-package-list)
- Soporte: [.NET](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core) · [.NET Framework](https://learn.microsoft.com/en-us/lifecycle/products/microsoft-net-framework)

## Python
Dentro del entorno virtual del proyecto; si no existe, no lo crees.
- Con `requirements.txt` y todas las versiones fijadas con `==`: `pip-audit -r requirements.txt --no-deps --disable-pip`. Cubre solo lo que está en la lista.
- Sin todas fijadas, `pip-audit -r` resuelve dependencias en un entorno temporal y puede ejecutar código de paquetes: pide permiso aparte.
- Entorno ya instalado: `pip-audit`
- Versiones nuevas: `python -m pip list --outdated --format=json`
- `pip-audit` no informa la severidad en su tabla: si no aparece, dilo.
- Simular (pip): `python -m pip install --dry-run <paquete>==<versión>`. Puede ejecutar código de paquetes sin wheel: avisa.
- Aplicar: cambia la versión en el manifiesto y reinstala con el gestor del proyecto (pip, Poetry, uv o Pipenv).
- Documentación: [pip-audit](https://github.com/pypa/pip-audit) · [pip list](https://pip.pypa.io/en/stable/cli/pip_list/) · [pip install](https://pip.pypa.io/en/stable/cli/pip_install/)
- Soporte: [Python](https://devguide.python.org/versions/) · [Django](https://www.djangoproject.com/download/)

## Java
Maven y Gradle no traen auditoría de vulnerabilidades. Consultar versiones puede descargar plugins o ejecutar código del build: no lo hagas sin permiso aparte.
- Vulnerabilidades: `osv-scanner scan -L <pom.xml o gradle.lockfile>`. Si no está instalado, "no verificado". Gradle necesita `gradle.lockfile`; no lo generes.
- En `pom.xml` resuelve las transitivas con un servicio externo (deps.dev); inclúyelo en el aviso de envío de datos.
- Versiones nuevas, solo con permiso: `mvn versions:display-dependency-updates`
- Aplicar: cambia la versión en `pom.xml`, `build.gradle*` o `libs.versions.toml`.
- Documentación: [OSV-Scanner](https://google.github.io/osv-scanner/supported-languages-and-lockfiles/) · [Versions Maven Plugin](https://www.mojohaus.org/versions/versions-maven-plugin/display-dependency-updates-mojo.html) · [bloqueo de dependencias en Gradle](https://docs.gradle.org/current/userguide/dependency_locking.html)
- Soporte: [Java (Oracle)](https://www.oracle.com/java/technologies/java-se-support-roadmap.html), que no aplica a otras distribuciones del JDK · [Kotlin](https://kotlinlang.org/docs/releases.html) · [Spring Boot, política](https://github.com/spring-projects/spring-boot/wiki/Supported-Versions) · [Spring Boot, fechas](https://spring.io/projects/spring-boot) (**pendiente**: la página abre, pero no se pudo verificar la tabla de soporte)

## Go
Define `GOTOOLCHAIN=local` y `GOFLAGS=-mod=readonly` solo para estos comandos.
- Vulnerabilidades: `govulncheck ./...`. No informa severidad: dilo.
- Versiones nuevas: `go list -m -u -json all`
- Los módulos que falten se descargan a la caché del usuario, no al proyecto: inclúyelo en el aviso.
- Aplicar: `go get <módulo>@<versión>` y después `go mod tidy`.
- Documentación: [presentación de govulncheck](https://go.dev/blog/govulncheck) · [comando govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck) · [módulos](https://go.dev/ref/mod)
- Soporte: [Go](https://go.dev/doc/devel/release)

## Rust
- Vulnerabilidades: `cargo audit`, solo si existe `Cargo.lock`: sin él, lo genera. Descarga la base de avisos a la carpeta del usuario: inclúyelo en el aviso.
- Versiones nuevas: `cargo outdated --root-deps-only`
- Simular: `cargo update -p <paquete> --dry-run`
- Aplicar: `cargo update -p <paquete>`; versión mayor: cambia `Cargo.toml`.
- Documentación: [cargo audit](https://github.com/rustsec/rustsec/tree/main/cargo-audit) · [cargo outdated](https://github.com/kbknapp/cargo-outdated) · [cargo update](https://doc.rust-lang.org/cargo/commands/cargo-update.html)
- Soporte: [política de seguridad](https://rust-lang.org/policies/security/) · [versiones publicadas](https://blog.rust-lang.org/releases/)

## Ruby
- Vulnerabilidades: `bundle-audit check`. Usa una base local que puede ser vieja: informa su fecha y actualízala (`bundle-audit update`) solo con permiso.
- Versiones nuevas: `bundle outdated --only-explicit`
- Aplicar: `bundle update <gema> --conservative`; versión mayor: cambia `Gemfile`.
- Documentación: [bundler-audit](https://github.com/rubysec/bundler-audit) · [bundle outdated](https://guides.rubygems.org/command-reference/bundle-outdated/)
- Soporte: [Ruby](https://www.ruby-lang.org/en/downloads/branches/) · [Rails](https://rubyonrails.org/maintenance)

## Otros
- `osv-scanner scan -L <lockfile>`, si está instalado y soporta el archivo. No uses `osv-scanner fix`.
- Si no lo cubre, "no verificado" y sugiere la herramienta oficial del stack.
- Documentación: [formatos compatibles](https://google.github.io/osv-scanner/supported-languages-and-lockfiles/) · [uso](https://google.github.io/osv-scanner/usage/)
