# garage-apt

The Debian/Ubuntu package of [Garage](https://garagehq.deuxfleurs.fr/) for a
single-node server with systemd socket activation, built from a public Garage
repository at a pinned commit. Packaging only: no Garage source lives here.

| | |
| --- | --- |
| `source.conf` | the Garage repository and the exact commit to build |
| `fetch-source.sh` | fetches that commit into `source/` and checks it |
| `build.sh` | fetches the source and builds the package in an Ubuntu 26.04 container (docker or podman): `dist/garage_VERSION_amd64.deb` |
| `Dockerfile` | the Rust build, then tests: socket activation, install, upgrade, reinstall, remove, purge, and lintian |
| `deb/` | the package: maintainer scripts, `changelog` (its newest entry is the version), man pages, `garage-admin`, `README.Debian` |
| `systemd/` | the package's units and default `garage.toml`, and the socket activation test |

The source today is [jsol/garage](https://github.com/jsol/garage), a fork with
systemd socket activation, until that is upstream; then `source.conf` points
at Garage itself.

## The package

- `/usr/bin/garage`; units `garage.service`, `garage.socket` (S3 API on
  `/run/garage-s3.sock`) and `garage-web.socket` (websites on
  `/run/garage-web.sock`); `/etc/garage.toml` (a conffile); a generated RPC
  secret in `/etc/garage-rpc-secret`. Nothing is enabled on install.
- `garage-admin` (root): the garage CLI inside the service's private network
  namespace, where RPC and the admin API listen:
  `sudo garage-admin status`, `sudo garage-admin bucket list`.
- Details: `deb/README.Debian.md` (installed as
  `/usr/share/doc/garage/README.Debian`).

## Releasing

1. Point `source.conf` at the new commit (the commit must be public), add a
   `deb/changelog` entry: the Garage version plus a packaging revision
   (`2.5.0-3` for a packaging change, `2.6.0-1` for a new Garage).
2. `./build.sh` locally; it runs every test.
3. Tag the version and push the tag: `.github/workflows/deb.yml` builds it
   again, attaches it to a GitHub release and publishes it to the apt
   repository (jsol/deb-tools' `apt-publish.yml`; the `apt` environment's
   secrets).

To try an unpushed commit, build from a local clone:

```sh
GARAGE_REPO_OVERRIDE=~/git/github.com/jsol/garage ./build.sh
```
