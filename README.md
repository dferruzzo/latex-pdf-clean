# latex-pdf-clean

Use a full, up-to-date **TeX Live** (`scheme-full`) from a Docker container,
without installing TeX on your machine.

The project provides two tools on top of the Docker image `dferruzzo/latex:latest`:

| Tool | Platform | What it does |
|---|---|---|
| [`texdocker`](#texdocker-native-like-tex-commands) | Linux/macOS | Makes `latex`, `pdflatex`, `xelatex`, `lualatex`, `luatex`, `latexmk`, `bibtex`, `biber`, ... behave like native commands |
| [`latex-pdf-clean`](#latex-pdf-clean-compile-and-clean-up) | Linux/macOS (Bash), Windows (PowerShell) | Compiles one `.tex` file to PDF with `latexmk` and removes the auxiliary files |

## Project layout

```
Dockerfile             TeX Live image (Ubuntu 22.04 + scheme-full from CTAN)
docker-entrypoint.sh   Image entrypoint: runs whatever command it is given
texdocker              Wrapper that runs TeX commands in the container
latex-pdf-clean        Bash: compile + clean up
latex-pdf-clean.ps1    PowerShell: compile + clean up
Install-Windows.ps1    Installs latex-pdf-clean.ps1 into your PATH
Setup-Alias.ps1        Adds PowerShell aliases (latex, lpc)
WINDOWS-QUICKSTART.md  Windows guide
.vscode/tasks.json     VS Code build tasks
test/                  Sample document (.tex, .bib, figure)
```

## Requirements

- Docker (or Podman, for `texdocker`), and permission to pull `dferruzzo/latex:latest`
  from Docker Hub. The image is about 2.25 GB and is downloaded on first use.
- Linux/macOS: `bash`.
- Windows: PowerShell 5.1+ and Docker Desktop.

If Docker needs `sudo` on your machine, add your user to the `docker` group.

---

## `texdocker`: native-like TeX commands

`texdocker` runs TeX Live commands in the container as if they were installed
locally. Your editor, Makefile or `latexmkrc` keep working as they are.

### Install

```bash
./texdocker --install            # creates symlinks in ~/.local/bin
./texdocker --install ~/bin      # or in another directory on your PATH
```

These commands are linked:
`latex pdflatex xelatex lualatex luatex tex pdftex xetex latexmk bibtex biber
makeindex makeglossaries xindy kpsewhich texdoc tlmgr`.

An existing file that is not a symlink is never overwritten.

To remove the links:

```bash
./texdocker --uninstall          # or: ./texdocker --uninstall ~/bin
```

### Usage

```bash
latexmk -pdf main.tex
latexmk -lualatex main.tex
latexmk -pdf -pv main.tex            # compile, then open the PDF on the host
latexmk -lualatex -pvc main.tex      # watch mode, rebuilds on save, opens the PDF once
lualatex main.tex
xelatex main.tex
biber main
kpsewhich article.cls
```

You can also run it without installing anything:

```bash
./texdocker lualatex main.tex
```

### How it works

- The symlink name is the command that runs inside the container.
- The current directory is mounted at the **same path** inside the container,
  so logs, error messages and SyncTeX show host paths. This is what editors such
  as VS Code LaTeX Workshop need.
- The container runs with your UID/GID, so generated files are owned by you.
  With Podman it uses `--userns=keep-id`.
- Caches persist in `~/.cache/texdocker`, including the LuaTeX font cache. The
  first `lualatex` run takes a few seconds longer; later runs are fast.
- The TeX command's exit code is returned, so `make`, CI and editors detect failures.
- A TTY is used only when the command runs in a terminal, so pipes and editors work.
- `TEXINPUTS`, `BIBINPUTS`, `BSTINPUTS` and `SOURCE_DATE_EPOCH` are passed through.

### Configuration

| Variable | Default | Purpose |
|---|---|---|
| `LATEX_IMAGE` | `dferruzzo/latex:latest` | Image to use |
| `TEXDOCKER_ENGINE` | `docker` | `docker` or `podman` |
| `TEXDOCKER_ROOT` | current directory | Host directory to mount. Set it to a parent directory if the document uses `../` files |
| `TEXDOCKER_ARGS` | (none) | Extra `docker run` arguments, e.g. `--network none` |
| `TEXDOCKER_VIEWER` | `xdg-open` (`open` on macOS) | Host command used by `latexmk -pv`/`-pvc`, e.g. `evince` or `zathura --fork` |

Example: a document that includes `../shared/refs.bib`:

```bash
cd ~/papers/article
TEXDOCKER_ROOT=~/papers latexmk -pdf main.tex
```

### Notes

- **Native TeX Live already installed:** `~/.local/bin` usually comes before
  `/usr/bin` in `PATH`, so the symlinks take precedence. To keep both, install the
  links into a directory that is not on your `PATH`, or into one that comes later.
- **Only the mounted directory is visible** inside the container. Absolute paths
  outside `TEXDOCKER_ROOT` (fonts, images, `.bib` files) are not found.
- **`-shell-escape`** works (e.g. `minted` uses the `pygmentize` in the image),
  but external programs must exist inside the image.
- **Viewers** (`latexmk -pv`, `-pvc`) run on the host. The container has no display,
  so `texdocker` replaces latexmk's previewer with one that only records which file
  to show, and opens that file with `TEXDOCKER_VIEWER`. With `-pvc` the viewer is
  opened once; most viewers reload the PDF on each rebuild. Without `-pdf`,
  `-lualatex` or `-xelatex` (or a `latexmkrc` setting), latexmk builds and opens a
  `.dvi` file.

---

## `latex-pdf-clean`: compile and clean up

Compiles one `.tex` file to PDF with `latexmk` (bibliography and cross-references
are resolved automatically), then removes the auxiliary files.

### Install on Linux/macOS

```bash
chmod +x latex-pdf-clean
./latex-pdf-clean your-file.tex                          # from this folder
sudo install -m 755 latex-pdf-clean /usr/local/bin/      # or system-wide
```

### Install on Windows

From the project folder in PowerShell:

```powershell
.\Install-Windows.ps1
```

This installs `latex-pdf-clean.ps1` to `$HOME\bin`, adds that directory to your
PATH and checks that Docker is installed. Restart the terminal afterwards. You can
also run `.\latex-pdf-clean.ps1 your-file.tex` straight from the project folder.

Optional: `.\Setup-Alias.ps1` adds the `latex` and `lpc` aliases to your PowerShell
profile. See [WINDOWS-QUICKSTART.md](WINDOWS-QUICKSTART.md) for more.

### Usage

```bash
latex-pdf-clean [-log] [-keep] [-c] <file.tex>           # Linux/macOS
```

```powershell
latex-pdf-clean.ps1 [-KeepLog] [-KeepAll] [-c] <file.tex>  # Windows
```

| Bash | PowerShell | Effect |
|---|---|---|
| `-log` | `-KeepLog` | Keep the `.log` file |
| `-keep` | `-KeepAll` | Keep all generated files (no cleanup) |
| `-c` | `-Clean` (or `-c`) | Clean up with `latexmk -c` instead of the built-in list (see below) |

`-c` cannot be combined with `-keep`. It runs `latexmk -c -bibtex <file.tex>` in
the container, which removes exactly the files latexmk recorded for that document
(including `.bbl`, `.lof`, `.lot`, `.xdv`, ...), and leaves other documents' files
in the same folder alone. It keeps the PDF and, on purpose, `.synctex.gz` so
editors can still jump between source and PDF. The log is kept with `-log`.

The image can be changed with `LATEX_IMAGE`, for example
`LATEX_IMAGE=dferruzzo/latex:v1 ./latex-pdf-clean report.tex`.

### What it does

1. Checks the arguments: exactly one existing `.tex` file and no unknown options.
2. Checks that `docker` is installed.
3. Runs `latexmk` in the container, mounting the file's directory at `/data`:

   ```bash
   docker run --rm --user "$(id -u):$(id -g)" -v "<tex_dir>:/data" \
     --entrypoint latexmk dferruzzo/latex:latest \
     -pdf -interaction=nonstopmode -file-line-error <file.tex>
   ```

4. Removes the auxiliary files: `.aux`, `.nav`, `.out`, `.snm`, `.toc`, `.vrb`,
   `.fls`, `.fdb_latexmk`, `.synctex.gz`, `.bbl`, `.blg`, `.bcf`, `.run.xml`,
   `.nlo`, `.dvi`, and `.log` unless `-log` is used. Nothing is removed with `-keep`.
   With `-c`, a second container run of `latexmk -c -bibtex` does the cleanup instead.
5. Prints the full path of the PDF, and of the log when `-log` is used.

It exits with an error when no file or more than one file is given, the file does
not exist or is not `.tex`, an unknown option is passed, or `docker` is missing.

### Examples

```bash
./latex-pdf-clean test/sample.tex          # compile, remove log
./latex-pdf-clean -log report.tex          # keep the log
./latex-pdf-clean -keep report.tex         # keep everything
./latex-pdf-clean -c report.tex            # let latexmk -c clean up
```

```powershell
latex-pdf-clean.ps1 report.tex
latex-pdf-clean.ps1 -KeepLog report.tex
latex-pdf-clean.ps1 -KeepAll report.tex
latex-pdf-clean.ps1 -c report.tex
```

### VS Code

`.vscode/tasks.json` has build tasks that use `latex-pdf-clean.ps1`. Run them with
`Ctrl+Shift+B`. On Linux/macOS, `texdocker` is usually simpler with LaTeX
Workshop: once the symlinks are installed, its default `latexmk` recipes work
unchanged.

---

## Docker image

The tools use the published image `dferruzzo/latex:latest`, so you only need the
`Dockerfile` to rebuild, customize or republish the image.

What the image contains:

- Ubuntu 22.04 with the latest TeX Live `scheme-full` from CTAN, updated with
  `tlmgr`. Documentation and sources are not installed.
- `ghostscript` (for `epstopdf` and EPS figures), `python3-pygments` (for `minted`),
  `make` and `git`.
- A pre-built LuaTeX font cache.
- TeX binaries on `PATH` through `/opt/texlive/bin/current`, which works on both
  x86_64 and aarch64.
- A generic entrypoint that runs the command it is given. With no command it
  prints the TeX version. It also makes `HOME` writable when the container runs
  as an arbitrary `--user`.

Build and publish:

```bash
docker build -t dferruzzo/latex:latest .
docker push dferruzzo/latex:latest
```

Use it directly, without the wrappers:

```bash
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/data" dferruzzo/latex latexmk -pdf main.tex
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/data" dferruzzo/latex lualatex main.tex
```

Images built before the generic entrypoint have `pdflatex` as their entrypoint.
Both wrappers pass `--entrypoint`, so they work with old and new images.

## Testing

```bash
cd test
../texdocker latexmk -pdf sample.tex       # or: ../latex-pdf-clean sample.tex
```

`sample.tex` uses a figure, a table and a BibTeX citation, which exercises the
bibliography pass.
