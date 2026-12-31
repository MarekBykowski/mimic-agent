# mimic-agent

The tool has two parts: a tool that builds mimic and its image, and an AI agent.

The AI agent needs a mimic that is built, runs and passes its checks before it can help with
building, development and other work in the project.

Docs: [wiki](https://github.com/MarekBykowski/mimic-agent/wiki).

## Install the tool

First, install the tool and its AI skills for mimic.

```sh
git clone https://github.com/MarekBykowski/mimic-agent.git ~/mimic-agent

# PATH and Tab completion, in every terminal and in Claude
echo 'export PATH="$HOME/mimic-agent/scripts:$PATH"' >> ~/.bashrc
echo 'source ~/mimic-agent/scripts/lib/completion.bash' >> ~/.bashrc
source ~/.bashrc

# Press Tab to see the subcommands
mimic-agent.sh <tab>
build   check   config  init    list    run     unpack  update
```

## Init the project

Then create a project, your working environment for mimic.

`mimic-agent.sh init` creates a project directory, e.g.:

```sh
mimic-agent.sh init my-project
```

with the standard layout:
```
my-project/
├── PROJECT.conf      # generated: MIMIC_REPO, IMAGE, QNX_SDP
└── .claude/
    ├── skills/       # the AI skills (committed)
    └── settings.json # mouse off: terminal copy/paste works
```

`mimic-agent.sh` needs to know where your `MIMIC_REPO`, `IMAGE` and `QNX_SDP` are. `IMAGE` is a packed image (`.mimic`).
Set them in `my-project/PROJECT.conf`.

| `PROJECT.conf` | What |
|---|---|
| `MIMIC_REPO` | the mimic clone, with `vendor/bmw` |
| `IMAGE` | a packed image `.mimic` (Mimic Hub) |
| `QNX_SDP` | the QNX SDP 8.0 folder (with `qnxsdp-env.sh`), from the QNX Software Center; licence activated (`~/.qnx/license`) |

e.g.:
```
MIMIC_REPO=~/work/repos/mimic
IMAGE=~/Downloads/bmw-b2b-0.1.7.mimic
QNX_SDP=~/qnx800
```

## Run it all

### Build and run mimic

```sh
cd my-project
```

Check config:
```sh
mimic-agent.sh config   # the paths in effect
```

Unpack image:
```sh
mimic-agent.sh unpack
```

`unpack` creates:
```
~/bmw-build/
├── inputs/conan_package.tzst   # IMAGE/package/
├── inputs/mimic-guest          # IMAGE/kernel/qcboot.ifs
├── sdp-extra/                  # IMAGE/kernel/qcboot.ifs, files the QNX SDP lacks and the camera stack
├── videos/                     # links to IMAGE/video/camera-*.mp4
└── hub/bmw.mimic               # vendor/bmw/hub/bmw.mimic
```

Then run:

```sh
mimic-agent.sh build mimic
mimic-agent.sh build image
mimic-agent.sh run
mimic-agent.sh check
```

### Use the AI skills

Made for Claude Code but should work with Copilot too.

Each skill is a folder with a `SKILL.md`. Claude Code reads `.claude/skills/<name>/SKILL.md`; the folder name is the command, e.g. `/mimic-diagnose`.

Start GitHub Copilot CLI with `--add-dir` for the two folders the skills read: the mimic repo (code, commits, `vendor/bmw`) and `~/bmw-build` (build and boot logs, images). Without it, Copilot reads files and runs commands only in the folder it was started in (`my-project`) and asks about every other folder; with `-p` it refuses at once. Copilot does not fill in `$ARGUMENTS`: the skills say in words where their arguments are.

```sh
claude
copilot --add-dir ~/work/repos/mimic --add-dir ~/bmw-build     # or Copilot
```

Navigation
```
/mimic-agent-skills
/mimic-what-next
```

Build & Boot Debugging
```
/mimic-diagnose
/mimic-diagnose --boot-log
/mimic-debug-guest qcarcam_rvc
/mimic-white-box-test gpio
```

Code Review & Testing
```
/mimic-review-commit ~/mimic/vendor/bmw HEAD
/mimic-test-commit ~/mimic/vendor/bmw HEAD
```


Image & Machine Configuration
```
/mimic-new-image
/mimic-machine-options tlmm
/mimic-image-size
```

Development
```
/mimic-emulation-depth gpio
/mimic-bsp-stacks video-demo
```

Security & Maintenance
```
/mimic-secrets-check ~/mimic/vendor/bmw HEAD
/mimic-license-audit
/mimic-cve-check
```

Documentation & Learning
```
/mimic-explain qcgpio
/mimic-explain TLMM
```

## Update

```sh
git -C ~/mimic-agent pull
cd <path-to-my-project>
mimic-agent.sh update
```

## Or as a plugin

The plugin needs the tool (see Install). Use it instead of `mimic-agent.sh update`, not with it: each skill would show twice.

```sh
claude plugin marketplace add MarekBykowski/mimic-agent
claude plugin install mimic@mimic

# update
claude plugin marketplace update mimic
claude plugin update mimic@mimic
```
