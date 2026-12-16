# Minecraft SMP en GitHub Actions

Servidor **Paper 1.20.6** con plugins, mundo persistente y túnel de **playit.gg**,
corriendo en un runner de GitHub Actions. Al terminar el turno guarda el mundo en
un Release y se relanza solo.

> ⚠️ **Esto es para pruebas o partidas chicas, no para hosting 24/7.**
> GitHub Actions no es un servicio de hosting de juegos: usarlo para un servidor
> continuo puede violar los Términos de Servicio de GitHub y la cuenta puede ser
> suspendida. Para algo estable usá Oracle Cloud Free Tier, un VPS, Fly.io,
> Railway o una PC propia. Más abajo hay alternativas.

---

## Qué hace

- Corre **5 h 15 min** por run y avisa en el chat 1 minuto antes de reiniciar.
- Hace `stop`, comprime el mundo y los datos de plugins, y los sube al Release
  **`backup`** del repo.
- Al arrancar restaura ese backup, así el mundo y las configuraciones sobreviven.
- Abre un túnel TCP con playit.gg para que entren desde Minecraft Java.
- Si el servidor crashea, igual intenta el backup y relanza (si el backup salió bien).
- Si cancelás el run, **no** se relanza.

Cada run es un runner nuevo: no hay IP pública ni disco persistente. Todo lo que
importa vive en el Release `backup`.

---

## Estructura

```
minecraft-smp/
├─ .github/workflows/minecraft.yml   # el workflow
├─ server/
│  ├─ server.properties              # config del servidor (online-mode=false)
│  └─ plugins/                       # acá caen los jars (no se commitean)
├─ scripts/
│  ├─ plugins.tsv                    # lista de plugins + URLs
│  ├─ install-plugins.sh             # descarga los plugins
│  └─ run-server.sh                  # arranca Paper y programa el stop
├─ custom-plugins/                   # tus .jar extra
└─ README.md
```

---

## Requisitos

- Cuenta de GitHub y un repo (recomendado **público**: los minutos de Actions son gratis).
- Cuenta gratis en [playit.gg](https://playit.gg).
- Cliente de Minecraft Java (1.20.6 o más nuevo; ViaVersion traduce).
- Opcional: `gpg` no hace falta instalarlo, el runner ya lo trae.

---

## 1. Publicar el repo

Creá un repo vacío en GitHub (por ejemplo `minecraft-smp`) y subí esta carpeta.

**Con GitHub Desktop**

1. `File > Add local repository` y elegí la carpeta `minecraft-smp`.
2. Si dice que no es un repo, aceptá **create a repository**.
3. Commit y **Publish repository**. Elegí **Public** si querés minutos gratis.

**Con Git en PowerShell (dentro de `minecraft-smp`)**

```powershell
git init -b main
git add .
git commit -m "Servidor Minecraft SMP en Actions"
git remote add origin https://github.com/TU_USUARIO/minecraft-smp.git
git push -u origin main
```

Verificá que esté `.github/workflows/minecraft.yml` (en el Explorador de Windows
activá `Ver > Mostrar > Elementos ocultos`).

---

## 2. Permisos de Actions

En el repo: **Settings > Actions > General > Workflow permissions** →
**Read and write permissions** → Save.

El workflow necesita `contents: write` (Releases) y `actions: write`
(relanzarse). Si el repo es de una organización, un admin tiene que habilitarlo.

---

## 3. playit.gg

1. Creá una cuenta en [playit.gg](https://playit.gg).
2. En **Agents**, creá un agente y copiá el **secret**.
3. En **Tunnels**, creá un túnel:
   - Tipo: **Minecraft Java** (TCP).
   - Origen/local: `127.0.0.1:25565`.
   - Asignalo al agente que creaste.
4. Copiá la dirección pública que te da playit (algo como
   `algo.playit.gg`). Esa es la IP para entrar.

El agente corre dentro del runner, así que `127.0.0.1:25565` es el servidor
correcto. No hace falta abrir puertos en ningún router.

### Bedrock (celular, consola, Windows Bedrock)

Geyser necesita **TCP y UDP en el mismo puerto**: desde Bedrock 26.60 la
señalización (para encontrar el servidor) va por TCP y el juego por UDP. Creá un
túnel con protocolo **TCP+UDP** ("Both"):

- Tipo: **Custom** con protocolo **TCP+UDP**.
- Origen/local: `127.0.0.1:19132`.
- Asignalo al mismo agente.

Guardá la dirección pública completa (`host:puerto`) y cargala en el secreto
`BEDROCK_HOST`. Si el túnel es solo UDP, los clientes de Bedrock actuales no van
a poder entrar aunque el puerto esté abierto.

---

## 4. Secretos

En **Settings > Secrets and variables > Actions > New repository secret**:

| Secreto | Obligatorio | Para qué |
|---|---|---|
| `PLAYIT_SECRET` | Sí | El secret del agente de playit.gg. |
| `BACKUP_PASSPHRASE` | Muy recomendado | Cifra el backup con AES256. Sin esto, el mundo y la base de AuthMe quedan públicos si el repo es público. |
| `OP_USERNAME` | Recomendado | Tu nombre exacto de Minecraft. Al entrar vas a ser OP (nivel 4). |
| `VOICE_HOST` | Opcional | Dirección `host:puerto` del túnel UDP de Simple Voice Chat. |
| `BEDROCK_HOST` | Para Bedrock | Dirección `host:puerto` del túnel TCP+UDP de Geyser (ej. `147.185.221.218:57840`). Sin esto Geyser anuncia la IP del runner y no se puede entrar desde Bedrock. |

Notas:

- **No cambies `BACKUP_PASSPHRASE`** si ya hay un backup cifrado: no se puede
  descifrar con otra frase. Guardala en un gestor de contraseñas.
- `OP_USERNAME` usa el UUID "offline" (el mismo que genera el servidor con
  `online-mode=false`). Escribí el nombre **con las mayúsculas exactas** con las
  que entrás.
- Si preferís un servidor solo para premium: poné `online-mode=true` en
  `server/server.properties`, quitá AuthMe de `scripts/plugins.tsv` y **no uses
  `OP_USERNAME`** (su UUID es offline y no coincide). En ese caso, agregá tu UUID
  de Mojang a mano en `server/ops.json` o usá LuckPerms. Para amigos no-premium,
  `online-mode=false` + AuthMe es lo más simple.

---

## 5. Arrancar

1. Pestaña **Actions > Minecraft SMP > Run workflow > Run workflow**.
2. Esperá el run. La primera vez tarda unos minutos: descarga Paper, los plugins
   y arranca el mundo.
3. Mirá el **Summary** del run: ahí aparece la versión y, si se pudo leer del log,
   la dirección de playit. La fuente de verdad es el dashboard de playit.
4. Cuando el log diga `Servidor listo: Done.`, ya podés entrar.

El servidor queda ~5 h 15 min y después se reinicia solo. Hay una pausa de unos
minutos entre runs (backup + nuevo runner).

---

## 6. Entrar

En Minecraft: **Multijugador > Conexión directa** y pegá la dirección de playit
(`algo.playit.gg`). No pongas `http://` ni el puerto si playit no te lo muestra.

La primera vez AuthMe te pide registrarte:

```
/register <clave> <clave>
```

Después, cada vez que entres:

```
/login <clave>
```

Si no podés moverte, romper bloques ni usar comandos, es que no iniciaste sesión.

### Desde Bedrock (celular, consola o Windows)

1. En Minecraft Bedrock: **Jugar > Servidores > Añadir servidor**.
2. Dirección: el `host:puerto` de `BEDROCK_HOST` (el túnel **TCP+UDP**).
3. La primera vez puede salir un aviso de conexión no segura ("trust on first
   use"): aceptalo.
4. Entrás como `.TuNombre` (Floodgate agrega el punto). AuthMe te pide
   `/register` / `/login` igual que a los de Java.
5. La voz por proximidad no existe en Bedrock: el mod no está disponible para
   esa edición.

Si Bedrock dice "no se pudo conectar", revisá que el túnel sea **TCP+UDP** y que
`BEDROCK_HOST` tenga el puerto correcto.

---

## 7. Administrar

Si configuraste `OP_USERNAME`, entrás como OP. Algunos comandos útiles:

| Comando | Para qué |
|---|---|
| `/op <nombre>` | Dar OP a un amigo (usá el nombre exacto). |
| `/lp user <nombre> permission set * true` | Dar todos los permisos con LuckPerms (opcional). |
| `/sethome`, `/home`, `/tpa`, `/warp`, `/spawn` | EssentialsX. |
| `/co i`, `/co rollback` | CoreProtect: investigar/revertir grief. |
| `/sit`, `/lay` | GSit. |

Este servidor está configurado como **semi-anarquía**: griefing, robos y PvP
están permitidos; no hay claims ni lápidas (al morir se dropea todo). Los
clientes modificados están bloqueados por GrimAC. AuthMe sigue siendo
obligatorio para proteger las cuentas en modo no-premium.

Si agregás OPs o cambiás configuraciones de plugins, el backup las guarda para el
próximo run.

---

## 8. Parar

**Actions > el run en curso > Cancel workflow.** El paso de relanzar tiene
`!cancelled()`, así que no vuelve a arrancar.

El backup tiene `if: always()`, así que intenta guardar aunque canceles. Si
cancelás muy rápido, puede que no llegue a completarse; en ese caso queda el
backup anterior.

Si el backup falla, el workflow **no** se relanza a propósito: así no se pisa un
backup bueno con un mundo a medio guardar. Revisá el error y volvé a arrancar a mano.

---

## Cómo funciona el ciclo

```
Run workflow
  ├─ checkout + Java 21
  ├─ descarga Paper 1.20.6 (SHA256 fijo)
  ├─ descarga plugins de scripts/plugins.tsv
  ├─ restaura Release "backup" (mundo + configs)
  ├─ agrega OP_USERNAME a ops.json
  ├─ abre playit.gg
  ├─ corre Paper 5h15 (avisa y manda "stop")
  ├─ backup cifrado + dividido → Release "backup"
  └─ gh workflow run (nuevo run)
```

- **Release `backup`**: guarda solo el último backup. Las partes se llaman
  `world-<run>-<attempt>.tar.gz[.gpg].part-000`, etc., y `world.parts` es el
  manifiesto que dice cuáles usar. Los backups viejos se borran para no acumular.
- **Límite de 2 GB por archivo** en Releases: por eso se divide en partes de
  1.8 GB.
- **RAM**: 5 GB (`SERVER_MEMORY`). El runner tiene 16 GB; podés subirla, pero
  dejá margen para el sistema y el backup.
- **Tiempo**: `STOP_AFTER_SECONDS=18900` (5h15) y `timeout-minutes: 350`.
  Si tu mundo es enorme y el backup tarda, bajá el stop a 4h45 o 5h.

---

## Backups

- Se guardan en **Releases > backup** del repo.
- Incluyen: `world`, `world_nether`, `world_the_end`, `ops.json`,
  `whitelist.json`, bans, `usercache.json`, `config/`, `bukkit.yml`,
  `spigot.yml`, `commands.yml`, `help.yml`, `permissions.yml` y las carpetas de
  configuración de `plugins/`.
- **No** incluyen los jars de plugins (se bajan de `plugins.tsv` en cada run) ni
  los logs.
- Si configuraste `BACKUP_PASSPHRASE`, el archivo está cifrado con AES256. Sin la
  frase no se puede abrir. El nombre del archivo y las partes son públicos, pero
  el contenido no.
- Si no configuraste la frase, el backup queda **sin cifrar**. En un repo público
  eso incluye el mundo y la base de AuthMe (hashes de contraseñas, no las
  contraseñas en texto plano, pero igual es información privada). Configurá la
  frase.

Para restaurar a mano:

```bash
# descargá world.parts y todas las partes del release backup
cat world-*.tar.gz.gpg.part-* > world.tar.gz.gpg
gpg -o world.tar.gz -d world.tar.gz.gpg
tar xzf world.tar.gz -C server
```

---

## Plugins

Están en `scripts/plugins.tsv`. El workflow los baja en cada arranque.

| Plugin | Versión | Para qué |
|---|---|---|
| EssentialsX + EssentialsXSpawn | 2.22.0 | `/sethome`, `/home`, `/tpa`, `/warp`, `/spawn`, `/msg` |
| AuthMe | 5.7.0 | `/register` y `/login` (obligatorio con `online-mode=false`) |
| LuckPerms | 5.5.71 | Rangos y permisos |
| Simple Voice Chat | 2.6.27 | Voz por proximidad (requiere mod en el cliente) |
| GSit | 3.9.0 | `/sit`, `/lay`, sentarse en escaleras |
| SkinsRestorer | 15.12.7 | `/skin set <nick>` en servidor no-premium |
| Chunky | 1.4.40 | Pre-generar chunks (`/chunky start`) |
| GrimAC | 2.3.75 | Anticheat: bloquea hacks (sin baneos automáticos) |
| Geyser-Spigot | 2.12.2 | Puente Bedrock ↔ Java (TCP+UDP en 19132) |
| Floodgate | 2.2.5 | Deja entrar a Bedrock sin cuenta Java (prefijo `.` en el nick) |
| CoreProtect CE | 25.0 | `/co i`, `/co rollback` |
| ViaVersion | 5.13.0 | Clientes más nuevos que 1.20.6 (hasta 26.4) |
| ViaBackwards | 5.13.0 | Clientes más viejos que 1.20.6 |
| ViaRewind | 4.2.1 | Clientes 1.8.x |

Para agregar un plugin propio: poné el `.jar` en `custom-plugins/` y commitealo.
El workflow lo copia a `server/plugins/`.

El workflow reescribe tres configs en cada arranque, así que no hace falta
tocarlas a mano: `plugins/Geyser-Spigot/config.yml` (puerto 19132, NetherNet y la
dirección pública), `plugins/floodgate/config.yml` (prefijo `.`) y
`plugins/AuthMe/config.yml` (máximo de registros por IP y punto permitido en el
nick).

Paper 1.20.6 está **EOL**. Los plugins de arriba son compatibles con esa versión;
ViaVersion se actualizó para que entren clientes nuevos. Si algún día migrás a
26.x, hay que actualizar Paper, Java y los plugins.

---

## Voz (opcional)

Simple Voice Chat necesita **UDP**, no TCP. Para que funcione desde playit:

1. Creá un segundo túnel en playit, tipo **UDP**, a `127.0.0.1:24454`.
2. Copiá la dirección completa que te da (incluye puerto).
3. Agregá el secreto `VOICE_HOST` con esa dirección (ej. `algo.playit.gg:12345`).
4. En el cliente, instalá la versión de **Simple Voice Chat** que corresponda a
   tu Minecraft:

   | Versión de Minecraft | Mod |
   |---|---|
   | 1.20.6 | 2.5.x (2.5.22 es la última) |
   | 1.21.x / 26.x (por ViaVersion) | 2.6.x |

5. Entrá y probá con `V` (tecla por defecto).

El workflow pone `backwards_compatibility=true` para que el plugin acepte tanto
los mods 2.5.x como los 2.6.x. Sin eso, el cliente 1.20.6 recibe
"Voice chat is not compatible" y no hay audio.

Si no te interesa la voz, no configures `VOICE_HOST` y listo; el plugin queda
cargado pero nadie va a poder conectarse a la voz desde afuera. En Bedrock no
hay voz por proximidad: el mod no existe para esa edición.

---

## Seguridad

- `online-mode=false` significa que **cualquiera puede escribir tu nombre**. Por
  eso está AuthMe: sin `/login` no podés moverte, romper ni usar comandos.
- No des OP a cualquiera. Para rangos usá LuckPerms.
- No pongas contraseñas, tokens ni datos privados en `server.properties` ni en
  archivos que se commitean.
- El Release `backup` es público en un repo público. Usá `BACKUP_PASSPHRASE`.
- El link/túnel de playit es público: cualquiera que lo tenga puede intentar
  entrar. AuthMe + whitelist (si la activás) ayudan.
- Si el servidor es solo para premium, cambiá a `online-mode=true` y quitá
  AuthMe; es más seguro y más simple.

---

## Problemas comunes

**"Falta PLAYIT_SECRET"**
Agregá el secreto en Settings > Secrets and variables > Actions. No lo pongas en
el YAML.

**playit no conecta**
- Revisá que el secret sea el del agente correcto.
- Revisá que el túnel esté asignado a ese agente y apunte a `127.0.0.1:25565`.
- Algunos IPs de datacenter pueden estar bloqueadas por playit. Probá de nuevo o
  usá otra red/túnel.
- Mirá `playit.log` en el artifact de logs si el run falla.

**"Outdated client" o no puedo entrar**
El servidor es 1.20.6; ViaVersion 5.13.0 deja entrar clientes hasta 26.4. Si tu
cliente es más nuevo, actualizá ViaVersion en `plugins.tsv`. Si no, probá con un
cliente 1.20.6.

**Me quedo trabado y no puedo hacer nada**
No iniciaste sesión en AuthMe. Escribí `/login <clave>`. Si es tu primera vez,
`/register <clave> <clave>`.

**No soy OP**
Configurá `OP_USERNAME` con tu nombre exacto y volvé a correr. El workflow agrega
tu UUID offline a `ops.json` sin borrar los OPs que ya estaban.

**El backup no existe o el run falla en "Restaurar backup"**
El primer run crea el Release `backup`. Si el repo no tiene permisos de escritura,
falla. Revisá Settings > Actions > General > Workflow permissions.

**"El backup está cifrado" y no tengo la frase**
Sin `BACKUP_PASSPHRASE` no se puede descifrar. Si la perdiste, borrá el Release
`backup` (perdés el mundo) y arrancá de cero.

**El backup tarda mucho / el job se corta**
Bajá `STOP_AFTER_SECONDS` en el workflow (por ejemplo a `17100` = 4h45) para dejar
más margen. También podés reducir el mundo o limpiar dimensiones viejas.

**Un plugin rompe el arranque**
Mirá el artifact `logs-<run>` (Actions > run > Artifacts) o el `console.log`.
Quitá ese plugin de `plugins.tsv` o movelo a `custom-plugins/` para probar.

**La voz no funciona**
Falta el túnel UDP, `VOICE_HOST`, o el mod en el cliente. Los tres son necesarios.

---

## Actualizar versiones

- **Paper**: en `.github/workflows/minecraft.yml`, cambiá `MC_VERSION`,
  `PAPER_BUILD` y `PAPER_SHA256`. El SHA y la URL salen de
  `https://fill.papermc.io/v3/projects/paper/versions/<version>/builds/latest`.
- **Plugins**: editá `scripts/plugins.tsv` con la nueva versión, el nombre del
  archivo y la URL. Probá el run y mirá el log.
- **Java**: si pasás a Paper 26.x, probablemente necesites Java 25 (cambiá
  `java-version` en `setup-java`).
- **Plugins propios**: `custom-plugins/*.jar`.

---

## Alternativas más estables

GitHub Actions sirve para probar, pero no está pensado para un servidor 24/7.
Opciones gratis o baratas:

- **Oracle Cloud Free Tier**: ARM Ampere, hasta 4 OCPU y 24 GB de RAM gratis
  (sujeto a disponibilidad). Es la opción gratuita más usada para Minecraft.
- **Un VPS**: Hetzner, Contabo, OVH, etc. Por unos pocos dólares al mes tenés
  IP fija, disco y el servidor siempre encendido.
- **Fly.io / Railway**: cómodos para contenedores, pero revisá límites de TCP/UDP
  y de volumen persistente.
- **Una PC propia + playit.gg**: si la dejás encendida, no dependés de Actions.

---

## Aviso

Este proyecto usa la EULA de Minecraft (el workflow escribe `eula=true`). Al
ejecutarlo aceptás la EULA. No está afiliado a Mojang, Microsoft, GitHub ni
playit.gg.

Usalo bajo tu responsabilidad. GitHub puede limitar o suspender cuentas que usan
Actions para hosting continuo; para un SMP serio, movelo a un VPS o a Oracle
Cloud.
