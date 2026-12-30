# KiCad 5.1.12 AppImage Builder

Progetto per creare un AppImage funzionante di KiCad 5.1.12 basato su Ubuntu 20.04, compatibile con Debian 11 e successive e altri sistemi Linux moderni (glibc 2.31+), per le architetture x86_64, aarch64 e armhf.

## Caratteristiche

- ✅ Basato su Ubuntu 20.04 (Focal Fossa)
- ✅ Include Python 3.8 bundled per il supporto agli script
- ✅ Include tutte le librerie KiCad (simboli, footprint, modelli 3D)
- ✅ Gestione corretta dei loader gdk-pixbuf per la compatibilità con sistemi moderni
- ✅ Disabilitazione di ibus per evitare conflitti con Debian 12
- ✅ Cache dei loader PNG rigenerato dinamicamente al runtime
- ✅ Variabili KiCad di sistema forzate verso le risorse bundled dentro l'AppImage

## Prerequisiti

- Docker installato e funzionante
- Circa 7-8 GB di spazio disco disponibile

## Build

Per costruire l'AppImage, esegui semplicemente:

```bash
./build_kicad_appimage.sh
```

Per default l'AppImage è per l'architettura della macchina (`uname -m`). Per un'altra architettura imposta `APPIMAGE_ARCH` (`x86_64`, `aarch64` o `armhf`):

```bash
APPIMAGE_ARCH=aarch64 ./build_kicad_appimage.sh
APPIMAGE_ARCH=armhf ./build_kicad_appimage.sh
```

Un'architettura diversa da quella della macchina viene emulata con QEMU, che deve essere registrato in binfmt_misc (per esempio `sudo apt install qemu-user-static binfmt-support` su Debian/Ubuntu); la build emulata è molto più lenta.

Lo script:
1. Costruisce l'immagine Docker con KiCad 5.1.12 e tutte le dipendenze
2. Crea l'AppDir con i binari e le librerie necessarie
3. Genera l'AppImage finale
4. Estrae l'AppImage nella directory `output/`

## Build Automatico con GitHub Actions

Il progetto include una workflow GitHub Actions che esegue il build automaticamente.

### Setup su GitHub

1. Crea un repository su GitHub
2. Aggiungi il remote e fai push:

```bash
git remote add origin https://github.com/TUO_USERNAME/kicad_appimage_builder.git
git push -u origin master
```

### Trigger della Workflow

La workflow si attiva automaticamente quando:
- ✅ Crei e pushi un tag che inizia con `v` (es: `v1.0.0`) → **Crea release con AppImage**
- ✅ Apri una Pull Request verso `master` → Build di test (no release)
- ✅ Avvii manualmente dalla sezione Actions di GitHub → Build on-demand

**Nota**: Push normali al branch `master` NON triggerano la workflow per evitare build inutili.

### Download degli Artifacts

Dopo ogni build riuscito:
1. Vai su **Actions** nel repository GitHub
2. Seleziona il workflow run completato
3. Scarica l'artifact `KiCad-5.1.12-<versione>-<architettura>-AppImage`

La workflow costruisce un AppImage per ogni architettura: x86_64 e aarch64 sui runner nativi di GitHub (aarch64 sul runner ARM64), armhf emulato con QEMU.

Gli artifacts sono disponibili per 30 giorni.

### Creare una Release

Per creare una release automatica con l'AppImage allegato:

```bash
# Crea e pusha un tag versione
git tag -a v1.0.0 -m "Release v1.0.0 - KiCad 5.1.12 AppImage"
git push origin v1.0.0
```

Questo creerà automaticamente:
- Una GitHub Release con l'AppImage scaricabile
- Note di release con istruzioni per l'uso
- Link permanente all'AppImage

## Output

L'AppImage generato sarà disponibile in:
```
output/KiCad-5.1.12-<versione>-<architettura>.AppImage
```

## Utilizzo

Rendi l'AppImage eseguibile (se necessario):
```bash
chmod +x output/KiCad-5.1.12-<versione>-<architettura>.AppImage
```

Esegui KiCad:
```bash
./output/KiCad-5.1.12-<versione>-<architettura>.AppImage
```

### Requisito FUSE (libfuse2)

Il runtime AppImage usa FUSE 2 per montare l'immagine, quindi sul sistema host deve essere presente `libfuse2`. Le distribuzioni recenti (Debian 12+, Ubuntu 22.04+) installano di default solo FUSE 3: se all'avvio compare l'errore `dlopen(): error loading libfuse.so.2`, installa la libreria:
```bash
# Debian 11/12, Ubuntu 22.04
sudo apt install libfuse2
# Debian 13+, Ubuntu 24.04+
sudo apt install libfuse2t64
# Fedora
sudo dnf install fuse-libs
# Arch Linux
sudo pacman -S fuse2
```

In alternativa, senza installare nulla, l'AppImage può essere estratta ed eseguita al volo (avvio più lento):
```bash
./output/KiCad-5.1.12-<versione>-<architettura>.AppImage --appimage-extract-and-run
```

Per evitare artefatti grafici con alcuni temi host moderni (per esempio Material GTK su Debian 13 MATE), l'AppImage forza di default il tema GTK `Adwaita`. Se vuoi provare un tema diverso:
```bash
KICAD_GTK_THEME=TraditionalOk ./output/KiCad-5.1.12-<versione>-<architettura>.AppImage
```

Il launcher evita inoltre di scrivere dentro l'AppImage montata in sola lettura, genera il cache `gdk-pixbuf` in `/tmp` e blocca il caricamento dei moduli `gio/gvfs` del sistema host quando sono incompatibili con le librerie bundled.

### Script Python con pcbnew

Con `--python` l'AppImage esegue il Python 3.8 interno, che ha già il modulo `pcbnew`, invece di avviare KiCad. Serve per gli script che leggono o generano file dal PCB (CPL, BOM, ecc.) senza un KiCad 5 installato nel sistema; funziona anche senza display:
```bash
./output/KiCad-5.1.12-<versione>-<architettura>.AppImage --python genera_cpl.py scheda.kicad_pcb
```

### Debug Mode

Per visualizzare informazioni di debug sul caricamento dei loader gdk-pixbuf:
```bash
KICAD_DEBUG=1 ./output/KiCad-5.1.12-<versione>-<architettura>.AppImage
```

## Struttura del Progetto

- `Dockerfile.kicad` - Dockerfile principale per costruire l'AppImage
- `build_kicad_appimage.sh` - Script di build che orchestra il processo
- `output/` - Directory contenente l'AppImage generato (esclusa da git)

## Note Tecniche

### Problemi Risolti

1. **Crash gdk-pixbuf**: Risolto copiando `gdk-pixbuf-query-loaders` dalla posizione corretta in Ubuntu 20.04
2. **Cache loader PNG**: Il cache viene rigenerato dinamicamente al runtime con i percorsi corretti
3. **Conflitti ibus**: Disabilitato completamente per evitare errori con glib in Debian 12
4. **Directory KiCad host-side**: `KICAD_SYMBOL_DIR`, `KICAD_TEMPLATE_DIR`, `KISYSMOD` e `KISYS3DMOD` vengono esportate dall'`AppRun` verso i path bundled nell'AppImage
5. **Temi GTK incompatibili**: il launcher forza `Adwaita` di default per evitare file selector e liste illeggibili con alcuni temi host
6. **Modelli 3D non visualizzati**: KiCad 5 cerca i plugin 3D (VRML/STEP) solo nel percorso fisso di compilazione o in `~/.kicad/plugins/3d`; l'`AppRun` copia lì quelli bundled
7. **Altri KiCad nel sistema**: KiCad 5 cerca i plugin 3D anche in `/usr/lib/<multiarch>/kicad/plugins/3d`. Se lì ci sono i plugin di KiCad 9 (wx 3.2), il caricamento fallisce contro la glib bundled (`libwx_gtk3u_core-3.2.so.0: undefined symbol: g_string_free_and_steal`); `kicad-isolated.sh` nasconde quella cartella in un mount namespace (`unshare -rm`)
8. **Launcher read-only safe**: il wrapper KiCad viene riscritto in build, il cache pixbuf vive in `/tmp` e i moduli `gio` host vengono disabilitati per evitare crash/symbol mismatch

### Compatibilità

Testato su:
- ✅ Debian 12 (Bookworm)
- ✅ Ubuntu 20.04 (sistema di build)

Dovrebbe funzionare su qualsiasi distribuzione Linux moderna con GLIBC 2.31+

## Licenza

Questo progetto è uno script di build per KiCad. KiCad stesso è distribuito sotto licenza GPL v3+.

## Riferimenti

- [KiCad Official Website](https://www.kicad.org/)
- [KiCad 5.1 PPA](https://launchpad.net/~kicad/+archive/ubuntu/kicad-5.1-releases)
- [AppImage Documentation](https://docs.appimage.org/)

## Uso delle risorse e test nell'immagine Docker

L'immagine Docker generata da questo progetto include i binari e tutte le risorse necessarie per eseguire KiCad e i plugin: le librerie condivise di KiCad vengono copiate in /usr/lib (derivate da /build/dist/lib), i binding Python (pcbnew) sono resi importabili in site-packages, e le librerie ufficiali (simboli, footprint e packages3d) sono collocate in /build/dist/share/kicad.

Esempi rapidi per testare interattivamente (da host):

- Avviare una shell interattiva nel container:
  docker run --rm -it -v "$(pwd)":/work kicad-build:latest bash

- Verifiche dentro il container:
  /build/dist/bin/kicad-cli --version
  kikit --version
  python3 -c "import pcbnew,kikit; print('pcbnew', getattr(pcbnew,'__version__','?')); print('kikit', kikit.__version__)"
  ls -la /build/dist/share/kicad/footprints /build/dist/share/kicad/symbols /build/dist/share/kicad/packages3d

Se si riscontrano errori di collegamento runtime, usare temporaneamente (dentro il container):

  export LD_LIBRARY_PATH=/build/dist/lib:$LD_LIBRARY_PATH
  export PYTHONPATH=/build/dist/lib/python3.8/site-packages:$PYTHONPATH

Nota: l'immagine è già configurata per non richiedere queste variabili nella maggior parte dei casi (le .so sono installate in /usr/lib e ldconfig è stato eseguito; i binding pcbnew sono copiati in site-packages).
