Torii.



The wrapper for the mess of all messes.
You ever wanted to see 
pacman, nix-env, apt, apk, zypper, slackpkg/pkgtools, rpm/dnf5, portage/emerge, and XBPS work on one system?
Here we are, and here you go, this is the tool that I built to unbreak this monster of a project. 
Thank you for coming to my seminar that is the first paragraph of this readme.

On a completely unrelated note, here is the actual README.md
---

## What is Torii?

Torii — The gateway to the nine tails.

Torii is a Bash-based package management gateway developed for FoxOS. It provides a common interface for interacting with nine independent package management ecosystems from a single operating system.

Torii is not a package manager in itself. It delegates operations to the native package managers and utilities of each supported ecosystem, preserving their respective package databases, dependency resolution mechanisms, and package formats.

It does not attempt to make nine package managers agree with each other. That would be a different kind of hell.

## Supported backends

| Backend | Package manager | FoxOS wrapper |
|---|---|---|
| Arch Linux | pacman | `pacman` |
| Debian | APT / dpkg | `foxapt` |
| Fedora | DNF5 / RPM | `foxdnf` |
| Gentoo | Portage / emerge | `foxemerge` |
| Void Linux | XBPS | `foxxbps` |
| Alpine Linux | APK | `foxapk` |
| Nix | Nix / nix-env | `foxnix` |
| openSUSE | Zypper / RPM | `foxzypper` |
| Slackware | Slackpkg / pkgtools | `foxslackpkg` |

Arch operates as the native host ecosystem. The remaining eight ecosystems operate within their respective root filesystems.

## Features

As of version 0.2.0, Torii provides:

- Backend readiness detection.
- Native package manager passthrough.
- Command execution within backend environments.
- Interactive backend shells.
- Cross-backend package discovery.
- Literal exact-name package searches.
- Local installed-package searches.
- Native package information retrieval.
- Global searches across supported backends.
- Backend-specific capability and error reporting.
- A manual page and automated regression suite.

## Usage

### Backend management

```sh
torii status
torii status --count
torii list
```

Backend status is reported using the following states:

| State | Description |
|---|---|
| `READY` | The backend satisfies its structural readiness checks. |
| `ABSENT` | The backend root filesystem is missing. |
| `DEGRADED` | One or more required backend components are unavailable. |
| `UNKNOWN` | The requested backend is not registered. |

Readiness does not guarantee repository availability, network connectivity, or successful package transactions.

### Package discovery

Search a specific backend:

```sh
torii search arch nano
torii search debian nano
torii search gentoo nano
```

Search all supported backends:

```sh
torii search -a nano
torii search --all nano
```

Without additional flags, Torii uses the native search behaviour of each package manager. Results may include matches against package names, descriptions, or other metadata.

### Exact package searches

```sh
torii search arch --exact nano
torii search -a --exact nano
```

The `--exact` flag searches for a full, literal package name rather than a partial name or description.

Package names containing regular expression metacharacters are treated literally by supported exact-search adapters.

```sh
torii search -a --exact 'libstdc++'
```

### Installed package searches

```sh
torii search debian --installed nano
torii search -a --installed nano
```

The `--installed` flag searches local package records without refreshing remote repositories.

Both search flags may be combined:

```sh
torii search -a --installed --exact nano
```

### Search capability matrix

| Backend | Broad | Exact | Installed | Installed + Exact | Info |
|---|---|---|---|---|---|
| Arch | Yes | Yes | Yes | Yes | Yes |
| Debian | Yes | Yes | Yes | Yes | Yes |
| Fedora | Yes | Yes | Yes | Yes | Yes |
| Gentoo | Yes | Yes | Yes | Yes | Yes |
| Void | Yes | Yes | Yes | Yes | Yes |
| Alpine | Yes | Yes | Yes | Yes | Yes |
| Nix | Yes | No | No | No | Yes |
| openSUSE | Yes | Yes* | Yes | Yes | Yes |
| Slackware | Yes | No | Yes | Yes | Yes |

\* Zypper exact repository searches do not support terms containing capability operators (`<`, `>`, or `=`).

Unsupported operations are reported explicitly rather than silently falling back to a different search mode.

### Package information

```sh
torii info arch nano
torii info fedora nano
torii info -a nano
```

Package information is retrieved using native backend utilities. The available metadata and output format vary between ecosystems.

Nix information queries accept a nixpkgs attribute path:

```sh
torii info nix nano
torii info nix python3Packages.requests
```

### Native passthrough

Torii allows direct access to the underlying package manager without requiring every native operation to be implemented as a Torii command.

```sh
torii native arch --version
torii native debian --version
torii native fedora --version
torii native gentoo --info
```

Arguments following the backend identifier are passed to its native package manager.

Native operations retain their normal behaviour, including operations that modify the backend.

### Command execution

Execute a command within a backend environment:

```sh
torii run debian cat /etc/os-release
torii run fedora rpm --version
torii run alpine busybox
torii run slackware sl
```

Commands must be available within the selected backend environment.

### Interactive shells

```sh
torii shell debian
torii shell gentoo
torii shell alpine
```

Torii launches the configured shell for the selected backend.

## Architecture

Torii is intentionally implemented in Bash and separates backend registration, validation, command dispatch, and package discovery into individual modules.

```text
Torii/
├── bin/
│   └── torii
├── lib/
│   ├── registry.sh
│   ├── health.sh
│   ├── dispatch.sh
│   ├── discovery.sh
│   └── backends/
│       └── search.sh
├── man/
│   └── torii.1
├── tests/
│   └── regression.sh
├── LICENSE
└── README.md
```

| Module | Responsibility |
|---|---|
| `bin/torii` | CLI entry point and command routing |
| `registry.sh` | Backend definitions and configuration |
| `health.sh` | Backend validation and readiness checks |
| `dispatch.sh` | Native execution and environment dispatch |
| `discovery.sh` | Discovery argument parsing and global orchestration |
| `backends/search.sh` | Backend-specific search and information adapters |
| `regression.sh` | Automated regression testing |
| `torii.1` | Manual page |

## Requirements

Torii is currently designed around the FoxOS environment.

A functional deployment requires:

- Bash.
- The appropriate native package managers and backend utilities.
- Configured backend root filesystems.
- The corresponding FoxOS package manager and execution wrappers.
- The permissions required to access and execute commands within those environments.

Non-native FoxOS backend roots are located under:

```text
/var/lib/foxos/roots/
```

Torii does not automatically create, bootstrap, or repair these environments.

Cloning this repository does not magically install eight additional Linux ecosystems on your computer.

## Running from source

```sh
git clone https://github.com/Not-Akagi/Torii.git
cd Torii
./bin/torii version
./bin/torii status
```

The functionality available will depend on the backend environments configured on your system.

## Exit status

Native execution preserves the underlying command's exit status.

For single-backend discovery:

- `0` — Successful query, including successful filters with no matches.
- `1` — Invalid arguments or unavailable backend, or a native command returning status 1.
- `2` — Unsupported discovery mode, or a native command returning status 2.
- Other native exit statuses are preserved.

Global discovery returns `0` if at least one attempted query returns `0`, and `1` otherwise.

Unavailable and unsupported backends are excluded from the attempted-query count. A successful query does not necessarily mean that a matching package was found.

Native package managers may report empty search results using different exit statuses. Torii preserves these distinctions rather than assuming that every nonzero result represents the same condition.

## Testing

Run the automated regression suite:

```sh
bash tests/regression.sh
```

The regression suite uses mocked backend commands to validate argument handling, dispatch, package filtering, capability restrictions, and exit-status behaviour.

Torii 0.2.0 has additionally undergone live integration testing against all nine FoxOS ecosystems within their documented capabilities.

## Current limitations

- Torii does not provide a universal dependency resolver.
- Packages are not automatically interchangeable between ecosystems.
- Native output formats are not normalized into a single schema.
- Global discovery queries backends sequentially.
- Nix exact repository searches are not currently supported.
- Nix installed-package searches require a defined profile scope.
- Slackware exact repository searches are not currently supported.
- Unified package installation, removal, and maintenance commands are not yet implemented.

These limitations are intentional where equivalent behaviour cannot currently be guaranteed.

## Development roadmap

| Version | Focus |
|---|---|
| 0.1.x | Core gateway, backend validation, and native dispatch |
| 0.2.x | Cross-backend package discovery |
| 0.3.x | Unified package transactions |
| 0.4.x | Backend maintenance and updates |
| 0.5.x | Machine-readable output and shell completion |
| 1.0.0 | Stable interface and documented behaviour |

Future functionality is subject to change as the individual ecosystems impose their own particular brands of suffering.

## Related projects

- [FoxCore](https://github.com/Not-Akagi/FoxCore) — The kernel project behind FoxOS.
- [FoxFetch](https://github.com/Not-Akagi/FoxFetch) — System information and ecosystem reporting.

## License

Torii is licensed under the GNU General Public License, version 2.0 only (GPL-2.0-only).

See [LICENSE](LICENSE) for details.

---

*One gateway. Nine tails. An unreasonable number of package managers.*
