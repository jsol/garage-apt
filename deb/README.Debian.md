# Ubuntu 26.04 amd64 package

Built by garage-apt (https://github.com/jsol/garage-apt) from the Garage
source commit in its `source.conf`:

```sh
./build.sh    # fetches the source, builds in a container: dist/garage_*_amd64.deb
```

No container needs to
run on the installed host. The Docker build tests signed S3 PUT/GET, inherited
HTTP listeners, RPC CLI access, restart, package installation, unit syntax,
configuration, secret and unit-state preservation during reinstallation,
removal, and purge behavior. The build runs Ubuntu's lintian on the package.

The package builds on Ubuntu 26.04 using its Rust toolchain and system
libraries. SQLite, LMDB, K2V, and metrics are enabled. Runtime library
dependencies are calculated with `dpkg-shlibdeps`. The version is the newest
entry of `deb/changelog`; `BUILD_JOBS` defaults to the number of CPUs.

Install on Ubuntu 26.04 amd64:

```sh
sudo apt install garage   # from the apt repository, or ./dist/garage_*_amd64.deb
```

The package installs `/usr/bin/garage`, `/etc/garage.toml`, and the systemd
service and socket units. It generates a root-owned, mode-0600 RPC secret at
`/etc/garage-rpc-secret` on first installation, preserving it on upgrades.
All units are **left disabled**, and no storage is initialized until startup.
Do not install over a differently configured existing Garage deployment
without reviewing its configuration and unit overrides first.

The default configuration is single-node, with `PrivateNetwork=yes`, S3 and websites on
systemd-owned Unix sockets (`/run/garage-s3.sock` and `/run/garage-web.sock`,
root-only until a drop-in sets `SocketGroup=`), and RPC/admin on loopback ports
3901/3903 inside Garage's network namespace. TLS belongs on your reverse proxy.
For a remote load balancer, override the socket's `ListenStream` to a reachable
host address and configure the host firewall.

After reviewing `/etc/garage.toml`, start and enable both units explicitly:

```sh
sudo systemctl enable --now garage.socket garage-web.socket garage.service
```

Access RPC with the CLI through `garage-admin` (as root), which enters only
Garage's network namespace and uses the RPC secret:

```sh
sudo garage-admin status
sudo garage-admin bucket list
```

By hand, it does this:

```sh
pid=$(systemctl show --property=MainPID --value garage.service)
test "$pid" -gt 0 &&
  sudo nsenter --target "$pid" --net -- \
    /usr/bin/garage -c /etc/garage.toml \
    --rpc-secret-file /etc/garage-rpc-secret status
```

Replace `status` with other CLI commands. Fetch a new PID after restarting.
S3 and websites are reachable on the host through their Unix sockets, without `nsenter`. Admin health is available via
`sudo nsenter --target "$pid" --net -- curl http://127.0.0.1:3903/health`.
Private networking prevents reaching remote peers and host-side telemetry
collectors; this configuration is not for a multi-node cluster.

After upgrading, explicitly restart the service to load the new binary:

```sh
sudo systemctl restart garage.service
```

Stopping only the service allows incoming requests to reactivate it. To stop
Garage completely, stop both `garage.socket` and `garage.service`. Removal stops
and disables both units. Purging removes the configuration and RPC secret,
but deliberately retains stored data in `/var/lib/garage` (backed by
`/var/lib/private/garage` with `DynamicUser`). Keep backups of data and secrets.
