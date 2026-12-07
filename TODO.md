# TAREAS

Lista de tareas pendientes del repo, ordenadas por prioridad — abordar de
arriba a abajo. Incluye la auditoría de dependencias de terceros en
`scripts/core/` (sesión 2026-12-06) y las tareas heredadas del antiguo
`TODO.md`.

## 1. [x] Arreglar `script::depends_on`

**Dónde**: `scripts/core/script.sh`

**Resuelto**: `script::depends_on` llamaba a `"$DOTFILES/bin/dot" package add
"$non_existing_command"`, binario que no existe en el repo (vestigio del
framework "dotly"; no existe ningún alias/función `dot` en ningún shell
config de este repo, así que esa ruta de auto-instalación era inalcanzable).
Afectaba de verdad a `scripts/mac/defaults` (`view_changed`, depende de
`git-delta`) y a `composer::update_all` (depende de `jq`).

Simplificado a una comprobación + aviso, sin intentar auto-instalar:

```bash
script::depends_on() {
	for cmd in "$@"; do
		platform::command_exists "$cmd" || die "\`$cmd\` is a dependency of this script. Please install it first."
	done
}
```

Ya no sourcea `scripts/package/recipes/_registry.sh`. Verificado con
`script::depends_on` sobre un comando existente y uno inexistente.

**Limpieza futura derivada** (ver tarea 8): `scripts/package/recipes/_registry.sh`,
`cargo.sh`, `git-delta.sh` y las funciones `registry::install`/`registry::is_installed`
quedan sin ningún caller — candidatas a borrado, mismo patrón que `docpars.sh`.

## 2. [x] Borrar `dot.sh`, `dotly.sh`, `dotfiles.sh` de `scripts/core`

**Dónde**: `scripts/core/dot.sh`, `scripts/core/dotly.sh`, `scripts/core/dotfiles.sh`

**Resuelto**: eran código muerto. No estaban en la lista de `_main.sh` (nunca
se sourceaban) y referenciaban directorios que no existen en esta estructura
(`dotfiles_template`, `installer`, `restorer`, `bin/`, `shell/` en la raíz).
`dotly.sh` y `dotfiles.sh` eran además casi idénticos entre sí — vestigios
del framework "dotly" original. Verificado con `grep -rln` que ninguna de sus
funciones (`dot::list_contexts`, `dot::list_context_scripts`, `dot::list_scripts`,
`dot::list_scripts_path`, `dotly::list_bash_files`, `dotfiles::list_bash_files`)
tenía callers reales. Borrados los tres ficheros.

**Funcionalidad a recuperar**: ver tarea 9 — listar/inventariar los scripts
del repo es útil, solo que había que reimplementarlo bien en vez de mantener
el vestigio roto.

## 3. [x] Bug real en `short_pwd`: shebang incorrecto en la versión "canónica"

**Dónde**: `scripts/filesystem/short_pwd` (la que de verdad se invoca) y
`scripts/core/short_pwd` (duplicado, ya borrado), más `scripts/core/documentation.sh`.

**Resuelto**: `scripts/filesystem/short_pwd` tenía shebang
`#!/usr/bin/env bash` pero el cuerpo usa sintaxis de expansión de parámetros
exclusiva de zsh (`${(j:/:)...}`, `${(M)...}`, `${(s:/:)...}`, `${(D)PWD:h}`),
así que fallaba con `bad substitution` al ejecutarlo tal cual. Se cambió el
shebang a `#!/usr/bin/env zsh` y se borró el duplicado `scripts/core/short_pwd`.

**Hallazgo adicional durante la verificación**: al cambiar a shebang zsh,
`--help`/`--version` dejaban de funcionar (`docs::parse` no imprimía nada).
Causa: zsh, a diferencia de bash, resetea `$0` al **nombre de la función**
mientras se ejecuta dentro de una función (opción `FUNCTION_ARGZERO`), y
`docs::parse`/`docs::_resolve_script_path` en `scripts/core/documentation.sh`
asumían que `$0` siempre es la ruta del script (comportamiento de bash).
Arreglado usando `${ZSH_ARGZERO:-$0}` (variable estable de zsh que no cambia
dentro de funciones) en vez de `$0` directo — no afecta a bash, donde
`ZSH_ARGZERO` no existe y cae al `$0` de siempre. Verificado que `--help`/
`--version` siguen funcionando igual bajo bash (`uuid_code`, `ip`) y ahora
también bajo zsh (`short_pwd`).

## 4. [x] Nota de atribución/licencia en `table.sh`

**Dónde**: `scripts/core/table.sh`

**Resuelto**: contenía código vendorizado de un repo de terceros
(`https://github.com/gdbtek/linux-cookbooks/blob/master/libraries/util.bash`)
sin indicar la licencia de origen. Verificado vía la API de GitHub:
licencia **MIT**, copyright (c) 2015 Nam Nguyen. También se detectó que la
rama `master` referenciada ya no existe (redirige a `main`). Actualizada la
cabecera del fichero con la atribución, el copyright, el enlace a la
licencia y la URL corregida a `main`. Sigue en uso
(`scripts/github/top_stargazers` llama a `table::print`), así que no era
candidato a borrado — verificado que `table::print` sigue funcionando igual
tras el cambio (solo afecta a comentarios).

**Nota menor relacionada**: `table::print` también depende del comando
`column` (de `util-linux` en Linux / `bsdutils` en macOS). Riesgo bajo —
normalmente viene preinstalado, pero no está 100% garantizado en imágenes
mínimas. Sin acción necesaria salvo que se detecte un entorno donde falte.

## 5. [x] Instalar lazygit en Linux (sin paquete apt)

**Origen**: heredada de `TODO.md`.

**Resuelto**: `brew install lazygit` (macOS) y `pacman -S lazygit` (Omarchy)
cubren los SO que realmente se usan — decisión explícita de **no** implementar
un fallback de binario de GitHub Releases para Debian/Ubuntu puro (no usado
hoy), para no mantener código sin un entorno real donde probarlo. Creado
`scripts/package/install_lazygit`: comprueba si ya está instalado, usa
`brew` o `pacman` según cuál exista, y si no hay ninguno de los dos hace
`die` con instrucciones de instalación manual
(https://github.com/jesseduffield/lazygit#installation). Verificado el
camino de "ya instalado" y el camino de "sin gestor nativo" (sin ejecutar
una instalación real).

**Nota**: la configuración ya existe en `shared/lazygit/.config/lazygit/config.yml`
y se symlinkea vía `stow.sh` — solo faltaba la instalación del binario.

## 6. [x] Instalar yazi en Linux (sin paquete apt)

**Origen**: heredada de `TODO.md`.

**Resuelto**: mismo enfoque y misma decisión que la tarea 5. Creado
`scripts/package/install_yazi` con la misma lógica (`brew`/`pacman`/`die`
con enlace a https://github.com/sxyazi/yazi#installation). Verificado en
real el camino de "ya instalado" (yazi ya estaba instalado en esta
máquina) y el camino de "sin gestor nativo" simulado.

**Nota**: la configuración ya existe en `shared/yazi/.config/yazi/yazi.toml`
y se symlinkea vía `stow.sh` — solo faltaba la instalación del binario.

## 7. [x] Revisar symlinks de configs pendientes (nvim, kitty, lazygit, waybar, yazi)

**Origen**: heredada de `TODO.md` ("ln config nvim, kitty, lazygit, waybar, yazi").

**Resuelto**: `nvim`, `kitty`, `lazygit` y `yazi` ya tienen paquete en
`shared/` (`shared/{nvim,kitty,lazygit,yazi}/.config/...`, mirror correcto
de `$HOME`). `scripts/stow.sh` no lista paquetes explícitamente — recorre
todos los subdirectorios de `shared/` (y de `linux/`/`macos/` según el SO) y
los stowea uno a uno, así que los cuatro ya quedan cubiertos sin tocar nada.
Verificado con `stow --simulate` sin conflictos para los cuatro.

`waybar` y `sway` **no existen como paquetes en ningún sitio** (`shared/`,
`linux/`, `macos/`) y **confirmado que es correcto, no un olvido**:
`linux/hypr/.config/hypr/hyprland.lua` carga
`require("default.hypr.omarchy")` y `dofile(.../omarchy/default/hypr/bootstrap.lua)`
— el escritorio Linux de este repo usa Hyprland vía el framework
**Omarchy**, que instala y gestiona su propia barra de estado (su propio
`waybar`) como parte de sus defaults de sistema en `/usr/share/omarchy/`,
fuera del árbol de dotfiles de usuario. `sway` (gestor de ventanas) y
`waybar` (barra de estado para Wayland) quedaron completamente superados
por esa migración — no hace falta crear paquetes de stow para ellos.

## 8. [x] Borrar recipes de `scripts/package/` que quedaron sin caller

**Dónde**: `scripts/package/recipes/_registry.sh`, `scripts/package/recipes/cargo.sh`,
`scripts/package/recipes/git-delta.sh`, y las funciones `registry::install`/
`registry::is_installed`.

**Resuelto**: el único caller real que quedaba era `scripts/package/add`
(nada más en el repo lo invoca a él tampoco, pero es un script de entrada
de uso directo, igual que `uninstall`/`export`/`import`, así que se mantiene
funcional). Se simplificó `add` para que ya no dependa del registry:
- Quitado `source ".../recipes/_registry.sh"`.
- Quitado el `--skip-recipe` y las llamadas a `registry::install`/`registry::is_installed`.
- Se queda solo con el bucle que prueba los gestores de paquetes nativos
  según el SO (`apt dnf yum brew pacman cargo` en Linux, `brew mas ports cargo`
  en macOS), que ya era autocontenido y no dependía de `$DOTFILES/bin/dot`.

Con eso, `_registry.sh`, `recipes/cargo.sh` y `recipes/git-delta.sh` se
quedaron sin ningún caller real — confirmado con grep y borrados. Probado
`add --help`, el camino de "ya instalado" (real, con `git`) y el camino de
"no se pudo instalar" (con un nombre de paquete inexistente, sin riesgo de
instalar nada real).

## 9. [x] Crear script de inventariado de scripts

**Origen**: derivada de la tarea 2 — `dot.sh`/`dotly.sh`/`dotfiles.sh`
listaban contextos y ficheros bash del repo, pero de forma rota (vestigios
del framework "dotly", referenciaban directorios inexistentes). La
funcionalidad en sí es útil como utilidad de desarrollo: inventariar qué
scripts hay por contexto (`scripts/<contexto>/`) y/o listar todos los `.sh`
del repo.

**Resuelto (v1)**: creado `scripts/utils/inventory`, siguiendo las
convenciones del repo (shebang bash, `set -euo pipefail`, `docs::parse "$@"`
para `--help`). Listaba `<contexto>/<nombre>` a profundidad 2, excluyendo
`core/`, con un argumento opcional de contexto para filtrar.

**Mejorado (v2)**: a petición del usuario, reescrito para que sea
interactivo con `fzf` (análogo a cómo lo hacía `dot`): filtra en vivo según
se escribe, se navega con flechas, y muestra el `--help` del script
resaltado en un panel lateral (`--preview`); al pulsar enter imprime por
stdout la ruta relativa del script elegido (no se ejecuta automáticamente —
algunos scripts del inventario son destructivos, p.ej. `system/empty_trash`
o `mysql/delete_db_starting_by`). Usa `script::depends_on fzf` (tarea 1) en
vez de reimplementar la comprobación.

**Comprobación de seguridad del preview**: como el preview ejecuta
`<script> --help` automáticamente al pasar el cursor por cada entrada (sin
confirmación), se verificó que los 78 scripts del inventario gestionan
`--help` sin efectos secundarios. Dos no usan `docs::parse`:
`git/git-status-report.sh` (tiene su propio parseo de `-h|--help` → `usage;
exit 0`) y `seo/sitemaps-extractor.sh` (solo ejecuta `curl`/`wget` si recibe
exactamente 2 argumentos; con uno solo —`--help`— se limita a mostrar el
menú). Ambos son seguros hoy, pero si se añade un script nuevo sin manejo
seguro de `--help`, el preview lo ejecutaría igualmente — tenerlo en cuenta
al añadir scripts nuevos al repo.

Probado `--help` de `inventory`, el listado base (78 scripts, `core/`
excluido), el comando de preview sobre una entrada concreta
(`git/amend --help`) y el pipe completo con `fzf --filter` (modo no
interactivo, ya que `fzf` normal requiere una TTY).

**Bug reportado por el usuario tras probarlo de verdad**: al moverse entre
scripts, el preview fallaba con `zsh:1: no such file or directory`. Causa:
`fzf` ya envuelve `{}` en comillas simples automáticamente (documentado en
`man fzf`: "{} ... is replaced to the single-quoted string of the current
line"), y el comando de preview lo envolvía *además* en comillas dobles
manuales (`"$DOTFILES/scripts/{}"`) — el resultado final contenía comillas
simples literales dentro de la ruta (`.../scripts/'git/amend'`), que no
existe como fichero. Arreglado quitando las comillas manuales
(`$DOTFILES/scripts/{} --help`): el prefijo sin comillas y el `{}`
autocitado por `fzf` se concatenan en un único token válido para el shell.
Reproducido el error exacto con `zsh -c` antes del fix y confirmado que
desaparece después, para varios scripts incluidos los dos sin `docs::parse`.

**Verificación final con `fzf` interactivo de verdad** (a petición del
usuario, en vez de solo simular el comando): lanzado `inventory` dentro de
una sesión real de `tmux` con TTY, enviando teclas reales y capturando la
pantalla (`tmux send-keys` / `tmux capture-pane`). Confirmado:
- Navegación con flechas (↑) actualiza el preview correctamente entre
  `docker/connect`, `filesystem/count_files_recursive`, `github/subdomains`,
  etc., sin ningún error.
- Filtrado escribiendo texto (`git-status`, `sitemaps`) muestra el `--help`
  correcto también para los dos scripts sin `docs::parse`.
- Enter sobre `seo/sitemaps-extractor.sh` imprime su ruta relativa por
  stdout y vuelve al prompt **sin ejecutar el script** (nada de
  `curl`/`wget`).

---

## Completadas (heredadas de `TODO.md`)

- [x] Instalar kitty
- [x] Instalar waybar *(confirmado obsoleto: superado por la migración a Hyprland/Omarchy — ver tarea 7)*
- [x] Instalar sway *(idem)*

---

## Contexto de la auditoría (para referencia)

Ya resuelto en commits previos (`b359ad3`, `0aaa560`, `2dee208`, `1fae7dc`, `4d31ddd`):
- Eliminada la dependencia externa `docpars` (binario Rust no usado por
  ningún script activo; `documentation.sh` ya cubre esa funcionalidad en
  bash puro).
- Corregidos shebangs rotos (`#!/bin/user/env bash` → `#!/usr/bin/env bash`)
  en `args.sh`, `collections.sh`, `self/utils/install.sh`, `self/utils/update.sh`.
- `clipboard.sh` y `notify.sh` integrados en `_main.sh` con fallback
  multiplataforma (`pbcopy`/`wl-copy`/`xclip`/`xsel`, `osascript`/`notify-send`)
  y manejo de error si falta el binario — correcto tal cual está, solo
  recordar que en Linux mínimo esas herramientas no vienen preinstaladas.
- `git.sh` depende del binario `git` — riesgo bajo, asumible en un repo de
  dotfiles de desarrollo, sin acción necesaria.
