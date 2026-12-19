# TAREAS

Lista de tareas pendientes del repo, ordenadas por prioridad — abordar de
arriba a abajo. Incluye la auditoría de dependencias de terceros en
`scripts/core/` (sesión 2026-12-06), la auditoría de convenciones con el
skill `audit-scripts` (sesión 2026-12-07), los hallazgos derivados resueltos
en sesión 2026-12-08 (tareas 18-20) y las tareas heredadas del antiguo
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

**Renombrado a `dot` (v3, sesión 2026-12-17)**: `scripts/utils/inventory`
→ `scripts/utils/dot`, en el `$PATH` vía el symlink
`shared/bin/.local/bin/dot` (mismo patrón que `git-status-report`). Ahora
también ejecuta:
- `dot <contexto> <script> [args…]` ejecuta el script directamente (`exec`).
  Rechaza `core/` y rutas con `/`.
- `dot [<query>]` abre el picker; tras elegir pide argumentos opcionales y
  confirmación `[y/N]` (por defecto cancela) — se mantiene la protección
  frente a scripts destructivos. Esc en `fzf` sale con 0.
- `docs::parse` solo se llama si `--help`/`--version` es el **primer**
  argumento: `docs::parse` mira todos los argumentos, así que si no,
  `dot git effort --help` habría mostrado la ayuda de `dot`.
- `DOTFILES` cae a `$HOME/.dotfiles-stow` si no está definido (solo lo
  exporta el `.zshrc` de macOS).
- Probado: modo directo (incl. `--help` del script destino, errores de
  script inexistente/`core`/`../..`, y `/bin/bash` 3.2 sin `DOTFILES`), y
  picker real en `tmux` (Esc, respuesta N, y con y sin argumentos).

---

## 10. [x] `self/install` dispara un prompt de sudo real al pedir `--help`

**Dónde**: `scripts/self/install`.

**Hallazgo**: `sudo -v` y el bucle de keep-alive (`while true; do sudo -n
true; sleep 60...`) se ejecutaban **antes** de `docs::parse "$@"`. Como
`docs::parse` es lo único que intercepta `-h|--help`, pedir la ayuda
(`self/install --help`) ya disparaba un prompt real de contraseña de
administrador y dejaba un proceso en background. Y como `scripts/utils/inventory`
(tarea 9) ejecuta `<script> --help` automáticamente al pasar el cursor por
cada entrada del picker, **pasar por `self/install` dentro de `inventory`
ya lo disparaba sin que el usuario pulsara nada**. La comprobación de
seguridad de la tarea 9 no lo detectó porque solo se fijó en si `--help`
tenía efectos secundarios *visibles* (ejecutar algo), no en si se pedía
sudo antes de llegar siquiera a mirar los argumentos.

**Resuelto**: reordenado el script para que `source
"$DOTFILES/scripts/core/_main.sh"` y el bloque de comentarios `##?` vayan
primero, seguidos de `docs::parse "$@"`, y solo después `DOTFILES_PATH`,
`sudo -v`, el keep-alive y el resto de efectos secundarios (incluido el
`source "$DOTFILES/scripts/self/utils/install.sh"`, que no tiene por qué ir
antes de `docs::parse`). Verificado con `DOTFILES="$PWD" ./scripts/self/install
--help`: imprime la ayuda y sale sin pedir contraseña ni lanzar el proceso
en background.

**Nota**: no se ha tocado nada más de este fichero (referencias rotas a
`$DOTFILES/bin/dot`, `os/`, `langs/`, la variable `DOTFILES_PATH` sin usar)
— eso queda para la tarea 11, que decide si el script se reescribe o se
borra entero.

## 11. [x] `self/install` y `self/update` dependen de un instalador "dotly" roto

**Dónde**: `scripts/self/install`, `scripts/self/update`,
`scripts/self/utils/install.sh`, `scripts/self/utils/update.sh`.

**Hallazgo**: son vestigios del framework "dotly" anteriores a la migración
a stow (mismo origen que `dot.sh`/`dotly.sh` de la tarea 2), pero a
diferencia de aquellos siguen siendo *entry points* ejecutables, no solo
librerías sin sourcear:

- `self/install` llama a `"$DOTFILES/bin/dot" self update` — ese binario no
  existe en el repo (confirmado en la tarea 1).
- Referencia `$DOTFILES/os/mac/brew/Brewfile`, `$DOTFILES/os/linux/brew/Brewfile`,
  `$DOTFILES/langs/python/requirements.txt`, `$DOTFILES/langs/js/global_modules.txt`
  — ni `os/` ni `langs/` existen como directorios en este repo.
- `DOTFILES_PATH="$HOME/.dotfiles"` se asigna en ambos scripts y no se usa
  en ninguno de los dos — y si se usara, sería la ruta equivocada (este repo
  vive en `~/.dotfiles-stow`).
- `self/utils/install.sh` (`install_macos_custom`/`install_linux_custom`)
  ejecuta `sudo truncate -s 0 /etc/paths` — comando destructivo a nivel de
  sistema, hoy inalcanzable por el punto anterior pero sigue en el código.
- `self/update` + `self/utils/update.sh` dependen de un binario `dotbot`
  (`DOTBOT_BIN="dotbot"`) y de `$DOTFILES/symlinks/conf*.yaml` — directorio
  `symlinks/` inexistente en el repo; todo ese mecanismo de symlinks está
  superado por `scripts/stow.sh`/GNU Stow. `project_status()` además
  compara contra la rama `master` hardcodeada, pero la rama por defecto real
  de este repo es `main`.

**Sugerencia**: decidir si se reescriben ambos scripts para que de verdad
usen `stow.sh` y las herramientas de `scripts/package/` que sí funcionan, o
si se borran junto con sus `utils/*.sh` igual que se hizo con `dot.sh` en la
tarea 2 — tal y como están hoy, ninguno de los dos caminos (`install`,
`update`) completa sin fallar. Esta decisión depende de la tarea 17: antes
de reescribir `self/install`/`self/update`, conviene fijar primero cuál de
los tres mecanismos de bootstrap del repo es el que se quiere mantener.

**Resuelto (borrado, no reescritura)**: con la tarea 17 ya resuelta,
`bootstrap.sh` cubre de verdad "instalación desde cero" (clonar + deps +
`scripts/stow.sh`), así que reescribir `self/install`/`self/update` para
que "usen `stow.sh` de verdad" habría sido construir una tercera variante
de algo que `bootstrap.sh` ya hace. Revisando qué parte de la funcionalidad
de `self/install` quedaba sin cubrir en ningún sitio, se confirmó que:

- La instalación de paquetes (Homebrew/Brewfile) ya la cubre
  `bootstrap.sh` desde la tarea 17.
- Las referencias a `pip install -r langs/python/requirements.txt` y
  `xargs npm install -g < langs/js/global_modules.txt` apuntan a
  `langs/`, directorio que no existe en el repo — no hay nada real que
  rescatar ahí.
- `composer global install` no tenía ninguna lista de paquetes asociada en
  el repo (a diferencia de `scripts/package/dump`/`import`, que sí
  gestionan un fichero de dump real) — tampoco había nada que preservar.
- El bloque de configuración de `git` era además contradictorio: pedía el
  ID de la clave de firma (`git_key_id`) y lo asignaba con `git config
  --global user.signingkey`, para inmediatamente deshacerlo con `git config
  --global --unset user.signingkey` (y lo mismo con `commit.gpgsign`,
  `tag.gpgsign`, `gpg.program`) — pedía un dato al usuario para no usarlo
  nunca. Más vestigio a medio terminar que funcionalidad real a conservar.
- `self/update`'s `self_update()` (git fetch + pull si va "behind") se
  solapa con `scripts/utils/sync_dotfiles`, que ya hace `git pull --rebase
  --autostash` como parte de su flujo (aunque centrado en sincronizar el
  `Brewfile`, no en re-aplicar symlinks) — no hacía falta una tercera
  variante de "actualizar el repo".

Con eso, no quedaba ninguna pieza de `self/install`/`self/update` que
mereciera reescribirse: todo lo útil ya estaba cubierto (tarea 17) o
apuntaba a algo que nunca existió en este repo. Borrados `scripts/self/install`,
`scripts/self/update`, `scripts/self/utils/install.sh`,
`scripts/self/utils/update.sh` y, de paso, `scripts/self/docker.textClipping`
(un recorte de Finder de macOS sin relación con el repo, suelto en el mismo
directorio). El directorio `scripts/self/` ha quedado vacío y se ha
borrado también. Confirmado con `grep -rln "scripts/self"` que no queda
ninguna referencia a estos ficheros en el resto del repo (solo aparecían
entre sí).

**Nota derivada**: durante la verificación se detectó que
`scripts/utils/sync_dotfiles` y `scripts/package/export` usan
`$HOMEBREW_BUNDLE_FILE_PATH`, variable que no parece definirse en ningún
sitio del repo (ni en `_main.sh` ni en ningún `.zshrc`) — con `set -euo
pipefail` activo en `sync_dotfiles`, esto debería fallar con "unbound
variable" al ejecutarse. No se ha investigado a fondo ni arreglado por ser
un hallazgo nuevo fuera del alcance de esta tarea — candidato a tarea 18 si
se quiere auditar.

## 12. [x] `symlinks/apply` tiene `docs::parse` comentado

**Dónde**: `scripts/symlinks/apply`.

**Hallazgo**: la línea `# docs::parse "$@"` está comentada, así que
`apply --help` no es un no-op: ejecuta la lógica real (detecta SO e invoca
`dotbot -d "$DOTFILES" -c "$CONFIG" ...`). Hoy falla con "command not
found" porque `dotbot` no está instalado y `$DOTFILES/symlinks/` no existe,
pero si `dotbot` se instalara alguna vez, pasar el cursor por esta entrada
en `inventory` (tarea 9) aplicaría symlinks reales sobre `$HOME` sin que
nadie pulse enter. Mismo mecanismo roto/superado que la tarea 11. Queda
además un comentario huérfano (`TODO - modificar tras esto no continua ->
symlinks::apply "conf.yaml"`).

**Sugerencia**: si se decide mantener este script, descomentar
`docs::parse "$@"` y colocarlo antes de cualquier lógica, igual que el resto
de scripts de `scripts/<contexto>/`. Si se resuelve borrar el subsistema
`dotbot` en la tarea 11, este fichero probablemente se borra con él.

**Resuelto (borrado)**: con la tarea 11 ya resuelta a favor de borrar el
subsistema `dotbot` (nada en el repo lo usa, superado por
`scripts/stow.sh`, ya integrado en `bootstrap.sh` desde la tarea 17), este
fichero quedó exactamente en la situación prevista. Confirmado antes de
borrar que era el único fichero en `scripts/symlinks/` y la única
referencia a `dotbot` que quedaba en todo el repo tras la tarea 11.
Borrado `scripts/symlinks/apply` y, al quedar vacío, el directorio
`scripts/symlinks/` también. Verificado con `grep -rln "dotbot\|symlinks/apply"`
que no queda ninguna referencia huérfana.

## 13. [x] `scripts/mac/defaults`: `${DOTFILES_PATH}` nunca se define

**Dónde**: `scripts/mac/defaults`.

**Hallazgo**: `DOTLY_SETTINGS_PATH=${2:-"${DOTFILES_PATH}/os/mac/settings"}`
usa `$DOTFILES_PATH`, pero esa variable no se define en ningún sitio
alcanzable desde este script (solo existe, con otro valor, dentro de
`self/install`/`self/update`, scripts no relacionados — ver tarea 11). Como
el script no tiene `set -euo pipefail` (ver tarea 14), esto no falla con
"unbound variable": se expande silenciosamente a vacío, y `defaults
export`/`defaults import` acaban operando sobre la ruta rota `/os/mac/settings`
(absoluta, inexistente en este repo).

**Sugerencia**: decidir la ruta real que debería usarse (p.ej. algo bajo
`$DOTFILES`) y corregir la referencia; al añadir `set -euo pipefail` (tarea
14) este tipo de variable indefinida pasaría a fallar alto y explícito en
vez de construir una ruta silenciosamente incorrecta.

**Resuelto**: cambiado `${DOTFILES_PATH}/os/mac/settings` por
`"$DOTFILES/scripts/mac/utils"` — reutiliza el directorio que este mismo
script ya usa para `view_changed` (`scripts/mac/utils/macos-11.0-defaults`),
así que `export`/`import` guardan y leen los `.plist` junto al snapshot de
referencia en vez de apuntar a un `os/mac/settings` que nunca existió.
Actualizado también el comentario `##?` de `--help` para reflejar la nueva
ruta por defecto. No se ha renombrado la variable `DOTLY_SETTINGS_PATH`
(vestigio de nomenclatura "dotly", como `DOTLY_INSTALLER`) — fuera del
alcance de esta tarea, que era solo arreglar la referencia rota.

**Verificado**: `bash -n scripts/mac/defaults` para sintaxis, y una
resolución aislada de la expresión `DOTLY_SETTINGS_PATH=${2:-"$DOTFILES/scripts/mac/utils"}`
confirmando que apunta a un directorio que sí existe. No se ha ejecutado
`defaults export`/`defaults import` de verdad para no volcar preferencias
reales del sistema al repo ni tocar `System Preferences`.

## 14. [x] Falta `set -euo pipefail` en varios scripts de `scripts/<contexto>/`

**Dónde**: `scripts/git/git-status-report.sh` (solo tiene `set -o
pipefail`), `scripts/mac/brew`, `scripts/mac/defaults`, `scripts/package/add`,
`scripts/package/dump`, `scripts/package/import`, `scripts/shell/zsh`.

**Hallazgo**: desviación de `BASH_BEST_PRACTICES.md`. Todos (salvo
`git-status-report.sh`, ya exceptuado en la tarea 9) llaman a `docs::parse`
antes de cualquier lógica real, así que no es un problema de seguridad del
`--help` (check 3) — es puramente la ausencia del modo estricto que sí
tienen el resto de scripts del repo.

**Sugerencia**: añadir `set -euo pipefail` tras el shebang en los seis
scripts bash listados (en `git-status-report.sh` valorar si conviene o si
su propio manejo de errores ya es suficiente, dado que no sigue el patrón
`docs::parse`).

**Resuelto (6 de 7)**: añadido `set -euo pipefail` a `scripts/mac/brew`,
`scripts/mac/defaults`, `scripts/package/add`, `scripts/package/dump`,
`scripts/package/import` y `scripts/shell/zsh`. Antes de aplicarlo se
revisó cada fichero en busca de patrones que `-e`/`pipefail` pudiera romper
(no solo "falta la línea"), y aparecieron dos casos reales que había que
ajustar para no cambiar el comportamiento:

- **`case $1 in` con cero argumentos** (`mac/brew`, `mac/defaults`,
  `shell/zsh`): bajo `-u`, invocar el script sin argumentos haría que
  `$1` sin definir abortara con "unbound variable" *antes* de llegar al
  `*)` del `case`. Para `mac/brew`/`mac/defaults` el resultado final ya era
  `exit 1` en ambos casos (solo cambiaba el mensaje de stderr), pero para
  `shell/zsh` el `*)` hace algo real: `docs::parse --help` (imprime la
  ayuda). Cambiado `case $1 in` → `case "${1:-}" in` en los tres para
  preservar el comportamiento exacto de antes. Verificado invocando los
  tres sin argumentos: `mac/brew` y `mac/defaults` siguen devolviendo
  `exit 1` sin más; `shell/zsh` sigue imprimiendo la ayuda y `exit 0`.
- **`pipefail` rompía el bucle de fallback entre gestores de paquetes**
  (`package/add`, `package/import`): varias líneas tienen la forma
  `comando_a_probar | log::file "..."` (en `add`) o
  `command_exists && header && package::X_import` (en `import`), donde el
  **último** elemento de la cadena es justo el que puede fallar de forma
  esperada (un gestor de paquetes no tiene el paquete, o un import
  concreto falla). Con `pipefail`/`-e` activos, el fallo de ese último
  elemento aborta todo el script en el primer intento, en vez de seguir
  probando el resto de gestores — justo el comportamiento que estos dos
  scripts necesitan (son bucles de "mejor esfuerzo" por diseño). `add` ya
  tenía `|| true` en el bucle de macOS pero no en el de Linux (asimetría
  ya existente antes de esta tarea); añadido allí también. En `import`,
  añadido `|| true` a las 7 líneas (una por gestor, incluidas las dos
  dentro del `if`/`elif` de Volta/NPM). Verificado el mecanismo de forma
  aislada: `false | true` bajo `set -euo pipefail` aborta el script; `false
  | true || true` no lo hace — confirma que el `|| true` añadido preserva
  "sigue con el siguiente gestor" en vez de "para en el primer fallo".
- `package/dump` no necesitó el mismo ajuste: ahí el último elemento de
  cada cadena (`output::answer "..."`) es un simple `echo` que no puede
  fallar, así que un fallo real del paso de dump de en medio ya queda
  exento de `-e` por ser parte no final de una lista `&&` (y eso no ha
  cambiado con esta tarea).

**Verificado**: `bash -n` en los seis ficheros, y `--help` real de cada uno
(seguro, no ejecuta lógica real — confirmado `exit 0` y la ayuda correcta
en los seis). No se ha ejecutado ninguna instalación/dump/import real
contra el sistema.

**`git-status-report.sh`: dejado sin cambios, no es un olvido**. Este
script hace múltiples llamadas a `git` donde un exit code distinto de cero
es una señal **esperada y manejada**, no un error: `git symbolic-ref
--short -q HEAD` falla a propósito en detached HEAD, `git rev-parse
--abbrev-ref --symbolic-full-name @{u}` falla a propósito cuando no hay
upstream configurado (caso muy común). Con `set -e`, un `var=$(comando)`
cuyo comando falla **sí aborta el script** incluso dentro de una simple
asignación — no hay excepción para asignaciones, a diferencia de los `&&`
vistos arriba. Añadir `-e` aquí rompería el informe en cualquier repo sin
upstream o en detached HEAD, que es precisamente parte de lo que este
script está diseñado para detectar y mostrar. Se mantiene solo con `set -o
pipefail` (lo que ya tenía).

**Hallazgos derivados, no corregidos (fuera de alcance de esta tarea)**:
- `mac/brew cleanup` también referencia `$DOTFILES/os/mac/brew/Brewfile`
  — mismo patrón de ruta rota (`os/` no existe) que la tarea 13 corrigió en
  `mac/defaults`. Además, la variable `optional_path_brewfile` que debería
  venir de `$2` nunca se asigna en ningún sitio del script.
  Y la respuesta del usuario a `output::question "Still want to perform
  the action?" confirm_action` se captura pero nunca se comprueba — el
  `brew bundle ... cleanup` se ejecuta igual responda lo que responda.
- `scripts/package/src/dump.sh` (sourceado por `dump`/`import`) construye
  **todas** sus rutas de volcado (`HOMEBREW_DUMP_FILE_PATH`,
  `APT_DUMP_FILE_PATH`, `CODE_DUMP_FILE_PATH`, `NPM_DUMP_FILE_PATH`,
  `PACMAN_DUMP_FILE_PATH`, `PYTHON_DUMP_FILE_PATH`, `SNAP_DUMP_FILE_PATH`,
  `VOLTA_DUMP_FILE_PATH`, `WINGET_DUMP_FILE_PATH`) bajo `$DOTFILES/os/...`,
  `$DOTFILES/langs/...` o `$DOTFILES/editors/...` — ninguno de esos tres
  directorios existe en este repo. Mismo patrón que las tareas 11 y 13,
  pero más extendido. Candidatos a una tarea futura (p.ej. tarea 19) que
  decida dónde deberían vivir esos ficheros de verdad, en la línea de la
  tarea 18 ya anotada para `$HOMEBREW_BUNDLE_FILE_PATH`.

## 15. [x] Funciones huérfanas (sin ningún caller) en `scripts/core/*.sh`

**Dónde**: `scripts/core/args.sh` (`args::has_no_args`, y por tanto
`args::total_is`, su única llamada), `scripts/core/clipboard.sh`
(`clipboard::copy`), `scripts/core/collections.sh` (`coll::is_empty`,
`coll::map`, `coll::filter`, `utils::not`, `utils::curry`),
`scripts/core/git.sh` (`git::current_branch`), `scripts/core/log.sh`
(`log::append`), `scripts/core/notify.sh` (`notify::send`),
`scripts/core/output.sh` (`output::answer_is_yes`, `output::h2`,
`output::h3`), `scripts/core/str.sh` (`str::split`).

**Hallazgo**: cero callers en todo el repo, confirmado también que
`_main.sh`/`scripts/core` no se sourcean desde ningún `.zshrc`/config de
shell interactivo (`macos/zsh`, `linux/zsh`, `shared/bash`), así que no es
que estén "disponibles a mano" en una sesión interactiva — son código
muerto, mismo patrón que `dot.sh`/`registry.sh` (tareas 2 y 8).

**Sugerencia**: confirmar que ninguna es parte de una API pública pensada
para scripts futuros antes de borrar; si no, borrarlas siguiendo el mismo
criterio que las tareas 2 y 8.

**Resuelto (borrado parcial — `clipboard.sh`/`notify.sh` conservados a
propósito)**: antes de borrar nada se revisó la sección "Contexto de la
auditoría" de este mismo `TODO.md` (commits previos a esta sesión), donde
ya se dejó constancia explícita de que `clipboard.sh` y `notify.sh` están
"integrados en `_main.sh` con fallback multiplataforma ... correcto tal
cual está" — es decir, una decisión previa y deliberada de mantenerlos
como API de utilidad para scripts futuros, no un olvido. Se respeta esa
decisión: **no se han tocado** `clipboard::copy` ni `notify::send`, pese a
tener cero callers hoy.

Para el resto no había ninguna decisión previa documentada, y además
mostraban señales adicionales de abandono genuino (no solo "nadie los
llama"): `collections.sh` tiene comentarios `# @todo Move to another
place` del propio autor sobre `utils::not`/`utils::curry`, y de hecho esas
dos funciones usan el namespace `utils::` dentro de un fichero llamado
`collections.sh` — inconsistencia que sugiere un refactor a medias, no una
API intencionadamente estable. Borrados:

- `scripts/core/args.sh` completo (`args::total_is`, `args::has_no_args`)
  — quedaba vacío tras quitar ambas, así que se borró el fichero entero.
- `scripts/core/collections.sh` completo (`coll::is_empty`, `coll::map`,
  `coll::filter`, `utils::not`, `utils::curry`) — mismo caso, fichero
  entero vacío tras quitarlas.
- `scripts/core/str.sh` completo (`str::split`) — mismo caso.
- `git::current_branch` de `scripts/core/git.sh` (se mantiene
  `git::is_in_repo`, que sí tiene caller real en `scripts/git/pretty-diff`).
- `log::append` de `scripts/core/log.sh` (se mantienen `log::ansi`,
  `log::header`, `log::success`, `log::error`, `log::warning`, `log::note`,
  `log::file`, `die` — todas con callers reales).
- `output::answer_is_yes`, `output::h2`, `output::h3` de
  `scripts/core/output.sh` (se mantiene el resto: `output::write`,
  `output::answer`, `output::error`, `output::solution`,
  `output::question`, `output::empty_line`, `output::header`,
  `output::h1_without_margin`, `output::h1`).

Actualizado `scripts/core/_main.sh`: quitados `args`, `collections` y
`str` de la lista de ficheros que sourcea (ya no existen); `clipboard` y
`notify` se mantienen en la lista tal cual.

**Verificado**: `bash -n` en `_main.sh`, `git.sh`, `log.sh`, `output.sh`.
Sourceado `_main.sh` de verdad y comprobado con `type` que
`git::current_branch`, `log::append` y `output::answer_is_yes` ya no
existen, que `git::is_in_repo`/`log::note` siguen presentes, y que
`clipboard::copy`/`notify::send` siguen presentes a propósito. Ejecutado
`--help` real de `scripts/utils/inventory`, `scripts/git/pretty-diff` y
`scripts/github/top_stargazers` (tres scripts que dependen de `_main.sh`
a través de rutas distintas) para confirmar que nada se rompió.

## 16. [x] ShellCheck no está instalado en este entorno

**Dónde**: entorno de desarrollo (no es un bug del repo).

**Hallazgo**: no se pudo ejecutar la pasada de ShellCheck del skill
`audit-scripts` sobre `scripts/` y `shared/bin/.local/bin/` porque el
binario no está instalado. El resto de comprobaciones (shebangs, strict
mode, `docs::parse`, código muerto, atribución) sí se hicieron y no
dependían de él.

**Resuelto**: instalado con `brew install shellcheck` (v0.12.0). Repetida
la pasada de `audit-scripts` sobre las tres poblaciones de scripts
(`scripts/<contexto>/*`, `scripts/core/*.sh`, `shared/bin/.local/bin/*` +
`lib/*.sh`), excluyendo `scripts/filesystem/short_pwd` (zsh, no bash —
ShellCheck no lo entiende). Los hallazgos de la pasada en sí (309 avisos)
se documentan en la tarea 21, separados de esta tarea porque esta era solo
sobre la falta del binario.

## 17. [x] Tres mecanismos de bootstrap distintos y en conflicto

**Dónde**: `bootstrap.sh` (raíz), `scripts/bootstrap.sh`, `scripts/stow.sh`,
`STOW-ESTRATEGY.md`, `CLAUDE.md`, y por extensión `scripts/self/install`/
`scripts/self/update` (tarea 11).

**Hallazgo**: investigando si `bootstrap.sh` + `scripts/stow.sh` ya cubrían
lo que `self/install`/`self/update` intentaban hacer (tarea 11), apareció
algo más amplio: hay **tres** scripts de "instalación desde cero" distintos
conviviendo, no coordinados entre sí.

- **`bootstrap.sh`** (raíz) — el que documenta `CLAUDE.md` ("Full bootstrap:
  installs Oh My Zsh, packages, then stows"). Viene de un script de
  "travis media" para un setup Omarchy/Arch (`git log`: `a00b603 feat: add
  bootstrap.sh from travis media`): instala paquetes pacman/yay, Oh My Zsh
  y sus plugins, configura zsh de Omarchy. Pero su función `stow_modules()`
  fue deshabilitada a propósito en el commit `b5a8178 feat: deprecation
  message in bootstrap stow option` — hoy es un stub que solo imprime
  `"has been deprecated!!, use scripts/stow.sh instead"` y no llama a
  `scripts/stow.sh`. Además, en el bloque final "Run Everything" **todas**
  las funciones de instalación están comentadas; solo se invoca
  `stow_modules` (el stub). Resultado: **`./bootstrap.sh` hoy no instala
  nada ni aplica ningún symlink**, solo imprime mensajes — contradice lo
  que dice `CLAUDE.md` que hace.
- **`scripts/bootstrap.sh`** — no mencionado en ningún sitio de `CLAUDE.md`,
  solo referenciado desde `STOW-ESTRATEGY.md` (documento de diseño). Es
  prácticamente una copia literal del bloque de ejemplo de la sección 4 de
  `STOW-ESTRATEGY.md`: clona el repo si no existe, instala dependencias
  base según el SO (`apt-get` en Linux; Homebrew + `brew bundle
  --file="$DOTFILES/macos/homebrew/Brewfile"` en macOS — ese `Brewfile` sí
  existe), y **sí llama correctamente** a `scripts/stow.sh` al final.
  Creado en el mismo commit que `scripts/stow.sh` (`80d553e feat: add
  scripts`) y nunca tocado desde entonces, mientras `scripts/stow.sh` sí
  recibió dos mejoras posteriores (`ff212f0`, `47cdb49`) — todo apunta a
  que es el diseño "oficial" según `STOW-ESTRATEGY.md`, pero quedó huérfano
  y sin documentar.
- **`scripts/stow.sh`** — el único de los tres que funciona de verdad y se
  usa en la práctica (confirmado en tareas anteriores).
- Ninguno de los dos `bootstrap.sh` cubre lo que además intentaba
  `self/install` (tarea 11): instalar paquetes pip/composer/npm, `chsh` a
  zsh, configurar `git user.email`/`user.name`/`signingkey` de forma
  interactiva.

**Sugerencia**: decidir un único punto de entrada de "instalación desde
cero" antes de tocar la tarea 11. Opciones a valorar: (a) fusionar lo útil
de `scripts/bootstrap.sh` (clonado + deps base + llamada real a
`scripts/stow.sh`) dentro de `bootstrap.sh` (raíz), reactivando su llamada
a `scripts/stow.sh` en vez del stub deshabilitado, y borrar
`scripts/bootstrap.sh`; o (b) borrar el `bootstrap.sh` de la raíz (el
enfoque Omarchy/Oh-My-Zsh puede vivir como paso aparte, p.ej. documentado
en `docs/`) y promover `scripts/bootstrap.sh` a ser el único bootstrap,
actualizando `CLAUDE.md` para que apunte a él. En cualquier caso, decidir
qué pasa con los pasos de `self/install` que no cubre ninguno de los dos
(pip/composer/npm, `chsh`, config de git) — o se incorporan al bootstrap
elegido, o se documentan como pasos manuales post-instalación.

**Resuelto (opción a)**: fusionado `scripts/bootstrap.sh` dentro de
`bootstrap.sh` (raíz) y borrado `scripts/bootstrap.sh`.

- Añadida `clone_dotfiles()` (de `scripts/bootstrap.sh`): clona
  `https://github.com/srioboo/dotfiles-stow.git` en `$DOTFILES_DIR` si el
  directorio no existe todavía — es un no-op en una máquina que ya tiene el
  repo (como esta).
- Añadido `OS=$(uname -s)` (ya lo tenía `scripts/bootstrap.sh`; `bootstrap.sh`
  solo leía `/etc/os-release` para `$ID`, que no existe en macOS).
  `install_packages()` ahora decide por rama: `$ID == arch` → `pacman`
  (igual que antes); si no y `$OS == Darwin` → instala Homebrew si falta y
  `brew bundle --file="$DOTFILES_DIR/macos/homebrew/Brewfile"` (la lógica de
  `install_deps_macos` de `scripts/bootstrap.sh`); si no y `$OS == Linux` →
  `apt-get install` con un array `PACKAGES_APT` nuevo (`stow git zsh nvim`,
  el mismo paquete de apt que traía `install_deps_linux`) como fallback para
  Linux no-Arch. Antes, cualquier máquina que no fuera Arch solo recibía un
  aviso y no instalaba nada.
- `stow_modules()` ya no es el stub deshabilitado: ahora llama a `bash
  "$DOTFILES_DIR/scripts/stow.sh"` (la lógica real, mantenida intacta —
  `scripts/stow.sh` no se ha tocado).
- Borrados `MODULES`, `BACKUP_SUFFIX`, `backup_file()` y `backup_conflicts()`:
  eran parte del mecanismo de stow directo (`stow -nv "$module"` sin `-d`/`-t`)
  que el propio commit `b5a8178` ya había dejado inalcanzable, y además
  asumían la estructura plana previa a la separación en `shared/`/`linux/`/
  `macos/` — código muerto y obsoleto a la vez, mismo criterio que las
  tareas 2, 8 y 15.
- `install_ohmyzsh`, `install_omz_plugins` y `setup_omarchy_zsh` se han
  dejado comentados en "Run Everything" tal cual estaban — no formaba parte
  de esta fusión decidir si se reactivan.

**Verificado** (sin ejecutar nada real contra el sistema ni contra `$HOME`):
`bash -n bootstrap.sh` para sintaxis; y una carga del fichero con solo las
definiciones de función (sin el bloque "Run Everything") en la que se
mockearon `brew`, `sudo`, `pacman`, `apt-get` y `bash` como funciones que
solo registran la llamada. Confirmado en esta máquina (Darwin, sin
`/etc/os-release`): `install_packages` entra en la rama `Darwin` y llama a
`brew bundle --file=.../macos/homebrew/Brewfile`; `clone_dotfiles` no hace
nada porque `$DOTFILES_DIR` ya existe; `stow_modules` invoca `bash
.../scripts/stow.sh` (la ruta correcta). No se ha corrido `scripts/stow.sh`
de verdad ni `brew bundle` de verdad — eso tocaría symlinks y paquetes
reales del sistema.

**Nota**: no se ha tocado `STOW-ESTRATEGY.md` (es un documento de diseño
genérico/aspiracional, no pretende reflejar el repo byte a byte) ni
`CLAUDE.md` (su descripción de `./bootstrap.sh` ya era correcta, solo que
el script no la cumplía — ahora sí la cumple).

## 18. [x] `$HOMEBREW_BUNDLE_FILE_PATH` sin definir en `sync_dotfiles`/`export`

**Dónde**: `scripts/utils/sync_dotfiles`, `scripts/package/export`.

**Hallazgo**: `$HOMEBREW_BUNDLE_FILE_PATH` se usaba en 4 sitios (3 en
`sync_dotfiles`, 1 en `export`) sin definirse en ningún sitio del repo —
confirmado con `grep -rn` que no hay ningún `export HOMEBREW_BUNDLE_FILE_PATH=`
ni en `_main.sh` ni en ningún `.zshrc`/config de `shared/`, `macos/`,
`linux/`. Con `set -euo pipefail` activo en ambos scripts, esto no es un
riesgo teórico: verificado (`bash -c 'set -euo pipefail; echo
"$HOMEBREW_BUNDLE_FILE_PATH"'` → `unbound variable`, exit 1) que ambos
scripts abortaban en la primera línea que toca `brew bundle`, antes de
hacer nada útil — **`sync_dotfiles` y `export` estaban rotos al 100%**.

Durante la verificación de `export` apareció el mismo patrón de ruta rota
que ya afectaba a la tarea 19 pero en otro fichero: `pip freeze
>"$DOTFILES/langs/python/requirements.txt"` y `ls -1
/usr/local/lib/node_modules | grep -v npm >"$DOTFILES/langs/js/global_modules.txt"`
apuntaban a `$DOTFILES/langs/...`, directorio que tampoco existe.

**Resuelto**: en `sync_dotfiles`, las 3 llamadas a `brew bundle` ahora usan
directamente `"$DOTFILES/macos/homebrew/Brewfile"` — el Brewfile real,
versionado y ya en uso por `bootstrap.sh` desde la tarea 17 (y symlinkeado
a `~/Brewfile` vía `stow.sh`), en vez de una variable de entorno fantasma.
En `export`, la línea de `brew bundle dump` se corrigió igual, y las dos
líneas de `langs/` se redirigieron a `$DOTFILES/scripts/package/dumps/`
(directorio nuevo, no gestionado por stow, creado con `mkdir -p` antes de
escribir) — la misma convención adoptada en la tarea 19 para que `dump`/
`export` conviven en un único sitio real en vez de cada uno inventando su
propia jerarquía rota.

**Verificado**: `bash -n` en ambos ficheros, y `--help` real de los dos
(seguro, `docs::parse` intercepta antes de cualquier lógica) confirmando
`exit 0` sin pedir nada a `brew`/`pip`/`npm`. No se ha ejecutado ningún
`brew bundle`/`pip freeze`/`ls node_modules` real contra el sistema.

## 19. [x] `scripts/package/src/dump.sh` apunta a `os/`, `langs/`, `editors/`

**Dónde**: `scripts/package/src/dump.sh` (consumido por `scripts/package/dump`
e `import`).

**Hallazgo**: confirmado que `os/`, `langs/` y `editors/` no existen en
ningún sitio del repo (solo `shared/`, `macos/`, `linux/`, `docs/`, `tmux/`,
`42-dotfiles/`, `scripts/`). A diferencia de la tarea 18, esto no fallaba:
cada función (`package::brew_dump`, `package::apt_dump`,
`package::code_dump`, etc.) hacía su propio `mkdir -p` del directorio
destino antes de escribir, así que ejecutar `dump` habría **creado en
silencio** una jerarquía `os/mac/brew/`, `os/linux/apt/`, `editors/code/`,
`langs/python/`, `langs/js/` nueva y paralela a la estructura real del
repo, duplicando además el propósito del `Brewfile` ya gestionado en
`macos/homebrew/Brewfile`.

**Hallazgo adicional durante la verificación**: `package::npm_dump` usaba
`$HOMEBREW_PREFIX` (`ls -1 $HOMEBREW_PREFIX/lib/node_modules`), variable que
tampoco se define en ningún sitio del repo — mismo patrón que la tarea 18.
Bajo `set -euo pipefail` (activo en `scripts/package/dump`), esto abortaría
con "unbound variable" en el camino `npm` sin `volta` instalado. Verificado
con el mismo método que la tarea 18 (`bash -c 'set -euo pipefail; echo
"$HOMEBREW_PREFIX"'` → `unbound variable`).

**Resuelto**: introducida `DUMPS_DIR="$DOTFILES/scripts/package/dumps"` —
directorio nuevo, no gestionado por stow (igual que el resto de `scripts/`),
que sirve de destino único para todos los volcados que no tienen ya un
sitio real en el repo:

- `HOMEBREW_DUMP_FILE_PATH`: en macOS, redirigido al Brewfile real y
  versionado `$DOTFILES/macos/homebrew/Brewfile` (mismo que la tarea 18,
  unifica `dump`/`export`/`sync_dotfiles`/`bootstrap.sh` en un único
  fichero); en Linux (sin paquete `linux/homebrew` equivalente hoy),
  `$DUMPS_DIR/linux-Brewfile`.
- `APT_DUMP_FILE_PATH`, `CODE_DUMP_FILE_PATH`, `NPM_DUMP_FILE_PATH`,
  `PACMAN_DUMP_FILE_PATH`, `PYTHON_DUMP_FILE_PATH`, `SNAP_DUMP_FILE_PATH`,
  `VOLTA_DUMP_FILE_PATH`, `WINGET_DUMP_FILE_PATH`: todos bajo `$DUMPS_DIR`,
  con un `mkdir -p "$DUMPS_DIR"` por función `*_dump` (antes cada una creaba
  un directorio distinto; ahora todas apuntan al mismo, sin cambiar el
  comportamiento de ninguna).
- `$HOMEBREW_PREFIX` en `package::npm_dump` cambiado a
  `"${HOMEBREW_PREFIX:-/usr/local}"` — mismo valor de siempre cuando la
  variable sí está definida (p.ej. tras `brew shellenv` en una sesión
  interactiva), pero ya no aborta cuando no lo está.
- Quitado el `mkdir -p` redundante de `package::code_import` (solo lee
  `$CODE_DUMP_FILE_PATH`, nunca necesitó crear su directorio).

**Verificado**: `bash -n` sobre `dump.sh`; `source`ado de forma aislada
(`DOTFILES=... bash -c 'source dump.sh; echo $HOMEBREW_DUMP_FILE_PATH'`)
confirmando que resuelve a `$DOTFILES/macos/homebrew/Brewfile` en esta
máquina (Darwin); y `--help` real de `scripts/package/dump` e `import`
(seguro, `docs::parse` intercepta antes de cualquier lógica). No se ha
ejecutado ningún `brew bundle`/`apt-mark`/`pip3 freeze`/etc. real.

## 20. [x] `[ utils::is_mac ]` nunca llama a la función — condición siempre falsa/verdadera

**Dónde**: `42-dotfiles/config/zsh/source-tools.sh` (el fichero realmente
sourceado por el `.zshrc` en uso) y `macos/zsh/source-tools.sh` (duplicado
byte a byte, encontrado durante la verificación).

**Hallazgo**: en `source_nvm()`, `if [ utils::is_mac ]; then ...` y en
`source_brew()`, `if [ ! utils::is_mac ]; then ...` — a ambos les falta la
sustitución de comando (`$(...)`). `[ utils::is_mac ]` no ejecuta la
función `utils::is_mac` (definida en `shared/bin/.local/bin/_utils.sh` como
`[[ "$(uname)" = "Darwin" ]]`): `[ STRING ]` con un único argumento
no vacío es simplemente un test de "string no vacío", así que la condición
es **siempre verdadera** en `source_nvm` y **siempre falsa** en
`source_brew`, en cualquier sistema operativo, sin mirar nunca el resultado
real de `uname`.

- `source_nvm()`: siempre toma la rama de macOS
  (`NVM_DIR="/opt/homebrew/opt/nvm"`), nunca la de `$HOME/.nvm`. Hoy es
  inofensivo porque este fichero solo se sourcea en la máquina macOS real
  del usuario, pero la rama `else` quedaría inalcanzable si este mismo
  `.zshrc` se usara alguna vez en Linux.
- `source_brew()`: el cuerpo (`eval "$(/home/linuxbrew/.linuxbrew/bin/brew
  shellenv)"`) nunca se ejecuta, en ningún sistema operativo.

**Hallazgo colateral, más relevante**: investigando dónde se sourcea
`macos/zsh/source-tools.sh` para confirmar el impacto real, apareció que
**nunca se sourcea** — `macos/zsh/.zshrc` (el `.zshrc` real, symlinkeado a
`~/.zshrc`) sourcea en su lugar `$DOTFILES_42_CONFIG/zsh/source-tools.sh`,
es decir, el fichero gemelo dentro de `42-dotfiles/` (confirmado también
que `42-dotfiles/config/zsh/zshrc` sourcea ese mismo fichero co-ubicado).
`macos/zsh/source-tools.sh` es un duplicado huérfano — mismo patrón que
`dot.sh`/`registry.sh` de las tareas 2 y 8 — mientras que el fichero que de
verdad importa para el shell interactivo del usuario está en
`42-dotfiles/`, directorio que `CLAUDE.md` describe como "School (42)
environment configs (not managed by stow.sh)" pero que en la práctica
también sirve de librería de funciones para el `.zshrc` personal de macOS.

**Resuelto**: corregido `[ utils::is_mac ]` → `utils::is_mac` y
`[ ! utils::is_mac ]` → `! utils::is_mac` en
`42-dotfiles/config/zsh/source-tools.sh` (el fichero realmente en uso).
Borrado `macos/zsh/source-tools.sh` (duplicado confirmado sin ningún
caller).

**Verificado**: `zsh -n` sobre el fichero corregido; aislado el mecanismo
(`bash -c 'utils::is_mac() { [[ "$(uname)" = "Darwin" ]]; }; if
utils::is_mac; then echo "mac branch"; else echo "else branch"; fi'` →
`mac branch` en esta máquina Darwin, confirmando que ahora sí se evalúa el
resultado real de la función). No se ha abierto una sesión nueva de shell
para los efectos de verdad (`source_nvm`/`source_brew` tocan `$PATH`/
variables de entorno de la sesión interactiva), evitando tocar el entorno
de esta sesión.

## 21. [ ] Hallazgos de la primera pasada de ShellCheck (sin aplicar)

**Dónde**: `scripts/<contexto>/*` (78 ficheros), `scripts/core/*.sh`,
`shared/bin/.local/bin/*` + `lib/*.sh` (excluido `scripts/filesystem/short_pwd`,
zsh).

**Nota**: a petición del usuario, esta tarea queda como **informe sin
aplicar**; se va abordando por subapartados (21.1 resuelta el 2026-12-12). 309 avisos en total
(1 error crítico de verdad, un puñado de errores/warnings reales, el resto
falsos positivos esperados o estilo de baja prioridad).

### 21.1 — [x] Crítico: `lib/_colors.sh` usa `::` en nombres de variable (no funcionaba)

**Dónde**: `shared/bin/.local/bin/lib/_colors.sh`, consumido por
`lib/_validation.sh`, `lib/_fs.sh`, `lib/_utils.sh` y el entry point real
`bin/dot-install`.

**Hallazgo**: todas las "variables" de esta librería están nombradas
`colors::red`, `colors::nc`, `colors::warning`, etc. Bash **no permite `:`
en el nombre de una variable en una asignación** — `colors::red=""` no es
una asignación de variable, es un intento de ejecutar un comando llamado
literalmente `colors::red=`. Confirmado ejecutándolo de verdad:

```
$ bash -c 'source lib/_colors.sh; echo "RESULT=[${colors::red}]END"'
lib/_colors.sh: line 129: colors::warning=WARNING:: command not found
RESULT=[]END
```

ShellCheck lo marca 84 veces como `SC2276` ("interpreted as a command name
containing '='") — el código más repetido de toda la auditoría — y además
`SC2154` ("colors is referenced but not assigned") en los tres ficheros
que consumen `${colors::error}`/`${colors::blue}`/`${colors::nc}` para sus
mensajes de error/warning/ok, más en `bin/dot-install` mismo. En la
práctica: cada mensaje coloreado de esa librería sale vacío (sin color ni
texto de prefijo) y cada vez que se sourcea `_colors.sh` imprime 32 líneas
de "command not found" por stderr. Mismo patrón de bug que la tarea 20
(`[ utils::is_mac ]`), pero con variables en vez de un test, y con mayor
impacto porque sí hay un entry point real (`bin/dot-install`) que depende
de ello.

**Resuelto** (sesión 2026-12-12): todas las variables renombradas a
`COLORS_<NOMBRE>` en mayúsculas (`colors::red` → `COLORS_RED`,
`colors::bg_navy` → `COLORS_BG_NAVY`, etc.). Las *funciones*
(`colors::init`, `colors::print_palette`, `colors::_init_tput`...) mantienen
`::`, que sí es válido para nombres de función. Ficheros de código:
`lib/_colors.sh`, `lib/_fs.sh`, `lib/_utils.sh`, `lib/_validation.sh`,
`bin/dot-install`; documentación: `README-scripts.md` (incluida la tabla de
convenciones, que ahora dice `NAMESPACE_VAR_NAME`), `lib/README.md`,
`bin/README.md`, `MIGRATION_GUIDE.md`, `BASH_BEST_PRACTICES.md`.

Arreglos colaterales:
- `colors::print_palette` usaba `${colors::navy_bg}` (inexistente) →
  `${COLORS_BG_NAVY}`; con `set -u` habría abortado.
- `lib/_utils.sh:36` usaba `echo` sin `-e`: como `_init_ansi` siempre
  sobrescribe los valores de `tput`, las variables contienen `\033` literal
  y solo se interpretan con `echo -e`.

Verificado: `source lib/_colors.sh` ya no imprime nada por stderr,
`${COLORS_ERROR}` contiene el prefijo, `colors::print_palette` funciona con
`set -euo pipefail` y ShellCheck pasa de 85 `SC2276` + 5 `SC2154` a 0 en
esos 5 ficheros.

**Pendientes detectados de pasada** (no arreglados):
- `colors::init` llama a `_init_tput` y después a `_init_ansi`
  incondicionalmente, así que los valores de `tput` nunca se usan (el
  comentario dice "fallback", pero no lo es).
- `COLORS_BOLD_RED`/`_GREEN`/`_ORANGE`/`_MAGENTA` se declaran vacías y
  nunca se inicializan.
- [x] **`bin/dot-install:66`** (`SC2168`, error) — `local vscode_dir=...`
  estaba fuera de una función. **Resuelto** (2026-12-12): renombrado a
  `VSCODE_DIR` (variable de script). Al probarlo salió un segundo bug que lo
  tapaba: `dot-install` nunca cargaba `lib/_utils.sh`, así que
  `utils::is_mac`/`utils::is_linux` daban "command not found" dentro del
  `if` (eso no dispara `set -e`) y la sección de plataforma **nunca se
  ejecutaba**. Añadido `source "${LIB_DIR}/_utils.sh"`. Verificado
  ejecutándolo con `HOME` y `DOTFILES_42` falsos en un directorio temporal:
  la sección de macOS crea los enlaces de VS Code correctamente.
- [x] **`bin/dot-install` apunta a configs que no existen en
  `42-dotfiles/config/`**: `kitty/kitty.conf`, `lazygit`, `waybar` y
  `yazi`. Solo existen `Code`, `tmux`, `vim` y `zsh`. Esas cuatro configs
  viven ahora en los paquetes stow de `shared/` (ver tarea 7). Como
  `fs::create_symlink` devuelve 1 y hay `set -e`, el script aborta en el
  primer enlace que falta (kitty en macOS, lazygit en la sección común).
  **Resuelto** (2026-12-12): eliminadas esas líneas de `dot-install`; stow
  se encarga de ellas. `42-dotfiles/` es una configuración antigua para un
  entorno de estudio sin stow y se irá eliminando poco a poco, así que no se
  duplican configs ahí. Verificado: `dot-install` termina con exit 0 en un
  `HOME` falso.

### 21.2 — [x] Errores reales (no falsos positivos)

- **`scripts/seo/sitemaps-extractor.sh:24`** (`SC2328`) —
  `` ALL_SITEMAPS=`grep "Sitemap" temp.txt | awk ... > sitemaps.txt` `` —
  la redirección `>` dentro de los backticks se lleva la salida antes de
  que la asignación la capture; `$ALL_SITEMAPS` queda siempre vacío
  (y además nunca se usa, `SC2034` lo confirma).
- **`shared/bin/.local/bin/dot-file-creation.sh:7,18`** (`SC2045`) —
  `for file in $(ls *.txt)` en `show_files_extensions`/
  `create_file_with_extension`: frágil con nombres con espacios/símbolos;
  usar el glob directamente (`for file in *.txt`).
- **`shared/bin/.local/bin/_colors.sh:121`** (la vieja, plana, distinta de
  `lib/_colors.sh`) — `print_all()` hace
  `echo "${color}tput setaf $x${reset}"`, pero `$reset` no existe en todo
  el fichero (el reset real se llama `$NC`) — el color nunca se resetea al
  imprimir la paleta de prueba.
- **`shared/bin/.local/bin/dot-install.sh:48`** (`SC1083`) —
  `.../snippets/{language}.json` sin comillas y sin loop: `{language}` es
  literal, nunca se expande a ningún lenguaje real — parece un bucle "por
  cada lenguaje" que quedó sin implementar.

**Resuelto** (sesión 2026-12-12):
- `sitemaps-extractor.sh`: quitada la asignación inútil; queda solo la
  redirección a `sitemaps.txt`. Al probarlo apareció otro fallo: con el
  `set -euo pipefail` añadido en la tarea 14, cada `grep` sin coincidencias
  abortaba el script en silencio (exit 1), así que la rama "No se ha
  encontrado" era inalcanzable. Añadido `|| true` a los tres `grep`.
  Probado con un `robots.txt` local (`file://`) con y sin sitemaps.
- `dot-file-creation.sh`: `for file in *.txt` con guarda
  `[[ -e "$file" ]] || continue` (sin ficheros no crea un `*.c` literal) y
  `touch "${file%.*}.c"` entrecomillado. Probado con `con espacio.txt` y
  con un directorio vacío.
- `_colors.sh` (la plana): `${reset}` → `${NC}`.
- `dot-install.sh`: **eliminada** la línea de snippets en vez de
  implementar el bucle. Es la versión antigua que sustituyó `bin/dot-install`
  (ver `MIGRATION_GUIDE.md`), que no enlaza snippets, y `42-dotfiles/` se
  está retirando poco a poco.

### 21.3 — [x] Falsos positivos esperados (candidatos a `# shellcheck disable` inline, no a arreglo)

- **`SC2154`** ×7 en `scripts/share/qr`, `scripts/mysql/truncate_database`,
  `scripts/image/optimize` (×2), `scripts/github/top_stargazers`,
  `scripts/git/git-co`, `scripts/filesystem/ddd` — todas usan una
  variable (`$contents`, `$database_name`, `$filename`, `$repo`, `$thing`,
  `$path`) que `docs::parse` inyecta dinámicamente a partir de la línea
  `##? Usage:` del propio script — invisible para ShellCheck porque la
  asignación ocurre dentro de una función sourceada, con el nombre
  calculado en tiempo de ejecución.
- **`SC1083`** en `scripts/git/git-status-report.sh:170` — `@{u}` es
  sintaxis de revisión de git (atajo de upstream), no de bash; ShellCheck
  no distingue que está dentro de un argumento a `git rev-parse`, no en
  código shell.

**Resuelto** (sesión 2026-12-12):
- **⚠ Corrección (2026-12-19): esta premisa era falsa — ver tarea 22.**
  `docs::parse` (la versión en bash puro de `documentation.sh`) **no**
  define ninguna variable: solo gestiona `--help`/`--version`. Quien las
  definía era el binario `docpars`, eliminado antes. Las directivas de
  abajo silencian un bug real en vez de un falso positivo.
- `SC2154`: comprobado en cada script que la variable sale de su línea
  `##? Usage:` (o de la opción `--thumb` en `optimize`). Añadido
  `# shellcheck disable=SC2154 # $<var> is set by docs::parse from the ##? Usage line`
  justo encima del primer uso. ShellCheck solo avisa en la primera
  referencia, así que basta con una directiva por variable, y no se
  desactiva SC2154 en todo el fichero (los avisos reales seguirían
  saliendo).
- `SC1083`: en vez de silenciarlo, `@{u}` → `'@{u}'` (es lo que recomienda
  ShellCheck; para git es idéntico). Verificado que
  `git rev-parse --abbrev-ref --symbolic-full-name '@{u}'` sigue
  devolviendo el upstream.
- Verificado: `bash -n` correcto en los 7 ficheros y 0 avisos
  SC2154/SC1083.
- **Corrección** (sesión 2026-12-17): quedaba una copia duplicada sin
  arreglar en `shared/bin/.local/bin/git-status-report.sh`. Borrada; en su
  lugar, `shared/bin/.local/bin/git-status-report` es un symlink relativo a
  `scripts/git/git-status-report.sh` (única fuente), así que sigue en el
  `$PATH` vía stow (`~/.local/bin/git-status-report`).

### 21.4 — [x] Código muerto detectado de pasada (en la `_colors.sh` vieja y plana)

**Hallazgo**: `$NOTE`, `$TEST_COLORS`, `$BGREEN`, `$BMAGENTA`, `$B_RED`
(declaradas en `shared/bin/.local/bin/_colors.sh`, la plana, no la de
`lib/`) no tienen ningún caller en todo el repo — confirmado con `grep -rn`
fuera del propio fichero. `$WARNING` en cambio sí se usa
(`42-dotfiles/config/zsh/source-tools.sh`), así que no es candidata a
borrado. `$OK`/`$ERROR` solo las usaba `dot-install.sh`, borrado el
2026-12-12 (código muerto: sin callers, sustituido por `bin/dot-install`),
así que ahora **también** quedan sin uso. `$B_RED=""` además parece un typo: la
variable que de verdad se construye y usa es `$BRED` (sin guion bajo),
nunca `$B_RED`.

**Resuelto** (sesión 2026-12-12): borradas `$B_RED`, `$OK`, `$ERROR`, `$NOTE`,
`$BGREEN`, `$BMAGENTA` y `TEST_COLORS=$(print_colors)`. También `$BRED` y
`$BBLUE`, que solo servían para construir `$ERROR`/`$NOTE`. Se quedan
`$WARNING` (+ `$BORANGE`), `print_colors` (lo usa `dot-test.sh`) y el resto
de colores base. Efecto extra: `source-tools.sh` carga este fichero en cada
zsh interactiva, y `TEST_COLORS` abría una subshell en cada arranque.
Verificado en bash y zsh: `$WARNING` sigue saliendo con color y
`print_colors` funciona.

### 21.5 — [ ] Resto: estilo/info de baja prioridad

**Estado actual** (re-pasada 2026-12-17, ShellCheck 0.12.0, mismo alcance
que la tarea 21): **174 avisos en 66 ficheros** — 19 `error`, 37 `warning`,
118 `note`. Ninguno es un bug confirmado; se dividen en los bloques de
abajo, ordenados por relación valor/esfuerzo. Tras 21.5.3: **168 avisos en
64 ficheros** (18 `error`, 32 `warning`, 118 `note`). Tras 21.5.1: **150
avisos en 49 ficheros**, ya **sin ningún `error`** (32 `warning`, 118 `note`).

#### 21.5.1 — [x] `SC2148` ×18 (eran 19): librerías sourceadas sin shebang ni directiva

ShellCheck lo marca como `error`, pero no lo es: son ficheros que solo se
cargan con `source`, sin shebang a propósito. Arreglo mecánico: añadir
`# shellcheck shell=bash` en la línea 1 (no un shebang, para no sugerir que
son ejecutables).

- `scripts/core/log.sh`, `scripts/core/script.sh`
- `scripts/package/package_managers/{apt,brew,cargo,dnf,pacman,yum}.sh`
- `scripts/package/src/dump.sh`
- `scripts/package/src/package_managers/{brew,cargo,composer,gem,mas,npm,pip}.sh`
- `shared/bin/.local/bin/_colors.sh`, `shared/bin/.local/bin/_utils.sh`

**Resuelto** (sesión 2026-12-19): añadido `# shellcheck shell=bash` como
línea 1 de los 18 ficheros (permisos intactos). 0 avisos `SC2148`; la
directiva no destapa avisos nuevos (los dos que salen en estos ficheros,
`SC2010` en `dump.sh` y `SC2034` de `$WARNING`, ya estaban en 21.5.5 y
21.5.2). De paso se confirmó que la `_utils.sh` plana **no** es código
muerto: la cargan `42-dotfiles/config/zsh/source-tools.sh` y `dot-test.sh`.
Verificado: `bash -n` en los 18; `_main.sh` (con `log.sh`/`script.sh`) carga
y funciona; las 13 librerías de `package_managers/` se pueden sourcear; y
`_colors.sh` + `_utils.sh` siguen funcionando sourceadas desde zsh.

#### 21.5.2 — [x] `SC2034` ×12 (eran 17; 5 eran de `test_bash.sh`, borrado en 21.5.3): variables "sin usar"

- **Muertas de verdad** en `shared/bin/.local/bin/lib/_colors.sh` (cero
  callers en el repo, comprobado con `grep -rn`): `COLORS_BOLD_RED`,
  `COLORS_BOLD_GREEN`, `COLORS_BOLD_ORANGE`, `COLORS_BOLD_MAGENTA`,
  `COLORS_RED_BRIGHT`, `COLORS_BLUE_BRIGHT`. Mismo caso que 21.4, pero en
  la `_colors.sh` de `lib/`. Decidir: borrar o mantener como paleta
  completa (y entonces silenciar con directiva a nivel de bloque).
  **Resuelto** (sesión 2026-12-19, a petición del usuario: borrar): quitadas
  las seis de sus tres sitios (declaración vacía, rama `tput` y fallback
  ANSI; −12 líneas, incluido el bloque "Combined modifiers", que quedaba
  vacío). Verificado: ninguna referencia en el repo, `bash -n` y
  ShellCheck sin avisos nuevos, las dos ramas (`tput` y ANSI con
  `TERM=dumb`) siguen pintando, `lib/_utils.sh`/`_fs.sh`/`_validation.sh`
  cargan con `set -euo pipefail`, y todas las `COLORS_*` que usan ellas y
  `bin/dot-install` siguen definidas. Quedan 6 `SC2034` (los dos puntos
  de abajo).
- **Falsos positivos** (librería sourceada, sí se usan desde fuera):
  `COLORS_OK` (16 usos), `COLORS_ERROR` (28), `COLORS_WARNING` (7),
  `COLORS_NOTE` (9) en `lib/_colors.sh`; `$WARNING` en la `_colors.sh`
  plana (la usa `42-dotfiles/config/zsh/source-tools.sh`). Silenciar con
  `# shellcheck disable=SC2034` + motivo.
- `scripts/shell/zsh:32` — `i` en `for i in $(seq 1 10)`: contador de
  bucle intencionado; cambiar a `_` o silenciar.

**Resuelto el resto** (sesión 2026-12-19):
- Falsos positivos: una sola directiva
  `# shellcheck disable=SC2034 # <motivo>` encima de la función que asigna
  las variables (`colors::init` en `lib/_colors.sh`, `activate_color` en la
  `_colors.sh` plana) — una directiva antes de una función cubre toda la
  función, así que no hace falta una por variable, y SC2034 sigue activo
  en el resto del fichero.
- `scripts/shell/zsh`: `i` → `_` en los **dos** bucles de benchmark
  (ShellCheck solo marcaba el segundo, pero son iguales).
- Verificado: `bash -n` en los 3 ficheros; las variables siguen saliendo
  con color (bash para `lib/`, zsh para la plana); `dot shell zsh --help`
  correcto. **0 `SC2034`** en todo el repo. Total: **138 avisos en 48
  ficheros** (20 `warning`, 118 `note`).

#### 21.5.3 — [x] Candidatos a código muerto detectados de pasada

- `shared/bin/.local/bin/test_bash.sh` — vestigio del instalador "dotly"
  (`DOTLY_LOG_FILE`, `DOTLY_INSTALLER`, flag `--continue` que asigna una
  variable que nunca se lee, colores `red`/`green`/`purple`/`normal` sin
  usar → 5 de los `SC2034`). Revisar si tiene algún uso; si no, borrar.
- `shared/bin/.local/bin/dot-config-macos.sh` — sin shebang, sin permiso
  de ejecución y sin ningún caller en el repo. Probablemente sustituido por
  `scripts/mac/defaults`; confirmar y borrar.

**Resuelto** (sesión 2026-12-17):
- `test_bash.sh`: **borrado**. Solo parseaba argumentos y definía
  variables; no hacía nada más ni tenía callers.
- `dot-config-macos.sh`: la hipótesis era **falsa** — `scripts/mac/defaults`
  solo exporta/importa plists en bruto, mientras que este fichero es la
  lista curada de ajustes (`defaults write`, Finder/Dock/teclado/pantalla…),
  y es la única copia. No se borra: **movido a `scripts/mac/apply_defaults`**
  (fuera de `shared/`, ya que es solo macOS), ejecutable con
  `dot mac apply_defaults`. Adaptado a las convenciones: shebang,
  `set -euo pipefail`, `docs::parse` con `##?`/`#??`, y
  `platform::is_macos || die`. Bajo `set -e`, los pasos best-effort no
  abortan: `osascript … quit` (ahora también "System Settings", el nombre
  desde macOS 13) con `|| true`, y los dos `systemsetup` con
  `|| log::warning` (no soportados en algunos Mac).
- **Importante para `dot`**: antes, el preview de `dot` habría ejecutado el
  script entero (`sudo -v` + todos los `defaults write`) al pasar el
  cursor, porque no gestionaba `--help`. Verificado con `sudo`/`defaults`/
  `osascript` sustituidos por espías en el `PATH`: `--help`, `-h` y `-v`
  no llaman a ninguno. ShellCheck: 0 avisos. **No se ha ejecutado** el
  script real (aplicaría los ajustes al sistema).

#### 21.5.4 — [x] `SC2086` ×64: variables sin comillas

Repartidas en 27 ficheros. Concentradas en `scripts/git/effort` (17) y
`scripts/seo/sitemaps-extractor.sh` (7); el resto son 1-4 por fichero
(`scripts/package/update_all` 4, `scripts/package/{install,uninstall,brew_cask_*}`
2 cada uno, …). Revisar caso a caso: en algunos el word-splitting es
intencionado (listas de paquetes pasadas a un comando) y la corrección
correcta es un array, no comillas.

**Resuelto** (sesión 2026-12-19): 59 `SC2086` (las demás ya cayeron en
21.5.3/21.5.5) en 24 ficheros → **0**. Total ShellCheck: **45 avisos en 19
ficheros, todos `note`**. Revisados uno a uno; solo uno era splitting
intencionado (`optimize`: `$extra_options` → array; y `$bash_params` en
`effort` → `${bash_params:+"$bash_params"}`). Detrás de las comillas
había **bugs reales**:
- `scripts/core/table.sh`: `table::print` hacía `echo $delimiter` antes de
  pintar la tabla (resto de depuración) → cada tabla salía precedida de
  una línea con `,`. Borrada.
- `scripts/package/{install,uninstall,brew_cask_install,brew_cask_uninstall}`:
  sin argumento, `[[ -z $1 ]]` con `set -u` abortaba con
  `$1: unbound variable` → `${1:-}`. Y los dos `brew_cask_*` usaban
  `brew cask install|uninstall|list`, **eliminados de Homebrew** → `brew
  install --cask`, `brew uninstall --cask`, `brew list --cask`.
- `scripts/git/pretty-log`: `echo ${commit}` sin comillas, y la línea del
  grafo empieza por `*` → en un directorio con ficheros, el glob se
  expandía y se copiaba al portapapeles un **nombre de fichero** en vez del
  hash. Reproducido en bash (`BBB_file` vs `abc1234`).
- `scripts/git/find`: `--grep=$1` → buscar varias palabras rompía el
  argumento. Comprobado con `GIT_TRACE`: llega `'--grep=ShellCheck false'`.
- `scripts/package/update_all`: `zimfw uninstall & zimfw install` los
  lanzaba **a la vez** sobre el mismo directorio de módulos → secuencial.
- `shared/bin/.local/bin/test_time_is_odd.sh` (bug destapado al probar, ya
  existía): `expr` sale con 1 cuando el resultado es 0, así que con
  segundos pares `set -e` abortaba → `$((10#$DATE_SECONDS % 2))` (`10#`
  evita el error octal con `08`/`09`). Probado con 00/07/08/09/28/41/59.
- Resto: comillas en `due-diligence`, `git-co`, `top_stargazers`,
  `tail_json` (+ `egrep` → `grep -E`), `mac/defaults`, `dump.sh`,
  `kill_named`/`brew *` (`grep -- "$1"`), `sitemaps-extractor.sh`,
  `port_owner`, `change_wallpaper`, `meteo_in`, `uuid_code` (`printf '%s'`
  en vez de `echo -n`), `42_monitoring.sh`, y aritmética de `effort`.
- Verificado: `bash -n`/`sh -n` en los 24 ficheros, 0 warnings, y pruebas
  con comandos espiados (`brew`, `fzf`, `jpegoptim`, `curl`, `wget`,
  `pbcopy`, `ps`, `kill`, `lsof`) — nada se ejecutó contra el sistema.

#### 21.5.5 — [x] Warnings de estilo/robustez sueltos

- `SC2046` ×7 (`$(...)` sin comillas): `scripts/docker/prune`,
  `scripts/git/{effort,show-remote-staled-branches,standup}`,
  `scripts/utils/delete_dist_parameters`, `shared/bin/.local/bin/42_monitoring.sh`.
- `SC2010`/`SC2011`/`SC2012` (`ls | grep`, `ls | xargs`):
  `scripts/intellij/add_code_templates`, `scripts/package/export`,
  `scripts/package/src/dump.sh`, `scripts/utils/open_intellij`,
  `scripts/filesystem/count_files_recursive_per_directory`.
- `SC2155` ×3 (`local x=$(...)` enmascara el exit code; importa con
  `set -e`): `lib/_colors.sh:139`, `lib/_fs.sh:39`, `lib/_utils.sh:88`.
- `SC2044` en `scripts/stow.sh:27` (`for` sobre salida de `find`): el
  script principal del repo; rompería con nombres de paquete con espacios.
- `SC2207` en `scripts/git/effort:215`.
- `SC1090` ×2 (`source` no constante) en `scripts/core/_main.sh` y
  `scripts/package/add`: esperado, silenciar con `# shellcheck source=/dev/null`.
- `SC2064` en `lib/_utils.sh:124` (`trap "$exit_func" EXIT`): **intencionado**
  (el nombre de la función debe expandirse al registrar el trap); silenciar
  con motivo.

**Resuelto** (sesión 2026-12-19) — 19 de 20 arreglados y el 20º
(`add_code_templates`) borrado (ver abajo). Total: **107 avisos en 36
ficheros**, todos `note` — **0 `error`, 0 `warning`**. Cambios:
- **Bug real** en `scripts/git/standup`: `--since=$(…)` sin comillas → los
  lunes `--since=last friday` se partía en dos argumentos y git tomaba
  `friday` como revisión. Entrecomillados `--since` y `--author`;
  comprobado con `GIT_TRACE` (y `date` espiado devolviendo `Mon`) que llega
  `'--since=last friday'` como un solo argumento.
- `scripts/docker/prune`: `docker ps -aq | xargs -r docker stop`. Antes,
  sin contenedores, `docker stop` sin argumentos fallaba y `set -e`
  abortaba **antes** del `prune`.
- `scripts/stow.sh`: `while read` sobre `find` y `LEVEL` como array (era
  `$LEVEL` sin comillas, word-splitting intencionado). Con `stow` espiado:
  14 llamadas = 14 paquetes (`shared/` + `macos/`), mismos argumentos.
- `count_files_recursive_per_directory`: bucle sobre `./*/` en vez de
  `ls | xargs sh -c` (que además metía el nombre del directorio dentro de
  un `sh -c`). Misma salida (`./dir/ N`), probado con un directorio con
  espacios y con uno vacío.
- `delete_dist_parameters`: `rm "${line%.yml.dist}.yml"` y `read -r`.
- `show-remote-staled-branches`: `while read` + `printf`, `egrep` →
  `grep -E`, y `|| true` para que sin ramas no salga con error por
  `pipefail`.
- `effort`: `${#paths}` (longitud del **primer elemento**, no del array) →
  `${#paths[@]}`; relleno de `paths` con `while read` en vez de
  `paths=($(git ls-files))` con `IFS` trucado; comprobación de línea vacía
  con `${commit_dates//[[:space:]]/}`.
- npm en `package/export` y `package/src/dump.sh`: glob en vez de
  `ls | grep -v npm`, manteniendo la semántica (excluye cualquier nombre
  que contenga `npm`). Probado con `npm`, `npm-check`, `typescript`, `@scope`.
- `open_intellij`: glob `*/*.app` (la última coincidencia es la versión más
  alta, como hacía `sort -r | head -1`) + `die` claro si no hay IntelliJ.
- `42_monitoring.sh`: `lsblk | grep -q lvm` (POSIX, es `#!/bin/sh`).
- `SC2155` ×3: `local x; x=$(…)`. `SC1090` ×2 y `SC2064`: directivas con
  motivo.
- Verificado: `bash -n`/`sh -n` en los 16 ficheros, 0 warnings en ellos, y
  pruebas de comportamiento con comandos externos espiados (`stow`,
  `docker`, `open`, `lsblk`, `date`) — nada se ejecutó contra el sistema.

**Borrado** (a petición del usuario): `scripts/intellij/add_code_templates`
hace `rm -rf` de `~/Library/Preferences/IntelliJIdea*/fileTemplates` y
luego lo enlaza a `$DOTFILES/editors/intellij/Code Templates/`, que **ya
no existe** (`editors/` se eliminó en la tarea 19): ejecutarlo borra las
plantillas reales y deja un symlink roto. Además, `~/Library/Preferences/
IntelliJIdea*` es el layout anterior a 2020. Sin callers; era el único
script de `scripts/intellij/`, así que el contexto desaparece.

**Hallazgo nuevo**: `scripts/git/effort` no imprime nada **ni con la
versión anterior a este cambio** (comparado en un repo de prueba, con y
sin rutas, con pseudo-TTY). Con `TERM=dumb` muere en `tput civis` por
`set -e`. Roto antes de 21.5.5; pendiente de investigar aparte.

#### 21.5.6 — [ ] Notas (`SC2004`, `SC2126`, `SC2059`, `SC2196`, `SC2162`, `SC2006`, …)

~40 notas de estilo puro (`$` innecesario en `$(( ))`, `grep | wc -l` →
`grep -c`, `egrep` → `grep -E`, `read` sin `-r`, backticks…). Más los
`SC1091` (×8, "not following" — esperado sin `-x`) y `SC2329` (×4,
funciones invocadas indirectamente, p. ej. vía `docs::parse`/dispatch).
Pasada de limpieza opcional.

**Orden sugerido**: 21.5.3 (borrar reduce el resto) → 21.5.1 → 21.5.2 →
21.5.5 → 21.5.4 → 21.5.6.

**Estado**: 21.1–21.4 resueltas (2026-12-12). Queda 21.5; la tarea 21 se
cierra cuando se complete o se decida dejar 21.5.6 sin hacer.

---

## 22. [x] Seis scripts dependen de variables que `docs::parse` ya no define

**Dónde**: `scripts/filesystem/ddd` (`$path`), `scripts/git/git-co`
(`$thing`), `scripts/github/top_stargazers` (`$repo`),
`scripts/image/optimize` (`$filename`, `$thumb`),
`scripts/mysql/truncate_database` (`$database_name`), `scripts/share/qr`
(`$contents`).

**Hallazgo** (sesión 2026-12-19, durante 21.5.4): estos scripts esperan
que `docs::parse` cree variables a partir de su línea `##? Usage:`. Eso lo
hacía el binario `docpars` (`eval "$(docpars -h "$doc" : "$@")"`), que se
eliminó como dependencia (ver "Contexto de la auditoría"). La versión
actual de `docs::parse` en `scripts/core/documentation.sh` solo gestiona
`--help`/`--version`, así que con `set -u` estos scripts **siempre**
fallan. Reproducido: `git-co other` → `thing: unbound variable`, rc=1.

La tarea 21.3 lo tomó por un falso positivo de ShellCheck y añadió
`# shellcheck disable=SC2154` — hay que quitar esas directivas al arreglarlo.

**Opciones**:
1. (Recomendada) Usar parámetros posicionales en cada script
   (`thing="${1:?Usage: git-co <thing>}"`, `--thumb` con un `case`). Seis
   cambios pequeños y explícitos.
2. Reimplementar en `docs::parse` el parseo de `Usage:` que hacía
   `docpars` — más código genérico y frágil para seis scripts.

**Resuelto** (sesión 2026-12-19, opción 1): cada script lee sus argumentos
posicionales tras `docs::parse "$@"` (que sigue gestionando `--help`/
`--version` antes), con `die "Usage: …"` si faltan o sobran. Quitadas las 7
directivas `SC2154` del 21.3 (0 restantes). Detalles:
- `ddd`: exige exactamente `hexagonal <path>`.
- `optimize`: bucle `case` sobre los argumentos; `-t`/`--thumb` en
  cualquier posición, error con opciones desconocidas o dos ficheros.
- `truncate_database` (destructivo, el nombre se interpola en SQL): solo
  acepta identificadores `^[A-Za-z0-9_]+$`; además `read` → `read -r`.
- `qr`: `contents="$*"`, así `qr hola mundo` funciona sin comillas.
- Verificado: `bash -n`, 0 `SC2154`; `--help` en los seis sale con 0 sin
  llamar a ningún comando externo (seguro para el preview de `dot`); uso
  normal, sin argumentos y con argumentos de más en los seis, con comandos
  espiados (`jpegoptim`, `mysql`, `curl`, `python2`, `csvsort`) y `git-co`
  con git real en un repo desechable (cambia de rama correctamente).
  Probado también que `truncate_database "shop'; DROP DATABASE x; --"` se
  rechaza sin llamar a `mysql`.

**Pendiente aparte**: `top_stargazers` depende de
`scripts/github/utils/repo_stargazers.py`, que es **Python 2**
(`#!/usr/bin/python2.7`, `urllib2`, `print` sin paréntesis), y de
`csvsort` (csvkit); ninguno está instalado en este Mac (macOS ya no trae
Python 2). El script de bash ya es correcto, pero no puede funcionar hasta
portar el `.py` a Python 3 o borrarlo.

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
