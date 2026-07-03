# Lazerwiki Standalone Deploy

Scripts and configs to package and run [lazerwiki](https://github.com/calubrecht/lazerwiki) as a standalone, one-file deployment.

## Building

To package Lazerwiki as a standalone service, checkout and build the ... (run the bootJar gradle target) and ... (run the buildWar script).

- copy `lazerwiki/build/libs/lazerwiki-X.X.X.X.jar` to `lazerwiki.jar` in root of this repo.
- copy `lazerwiki/src/main/sql/lazerwiki.db` to root of this repo.
- copy `lazerwiki-ui/dist/lazerwiki-ui-sa.jar` to `lib/` in this repo.

If Java JRE (version 17 or higher) is not on the path, add the full path to the JRE to the appropriate service script.

## Linux

- Run `lazerwiki.sh` directly for local/manual testing (listens on 8080 by default; set `LW_WEBSERVER_PORT` to change).
- To install and run as a systemd service, run `sudo ./install.sh`. It will:
  - Verify Java 17+ is installed.
  - Prompt for the port lazerwiki should listen on.
  - Create the `lazerwiki` system user and the install directory (default `/opt/lazerwiki`), via `systemd-sysusers`/`systemd-tmpfiles`.
  - Copy the jar, db, and lib files into place, and create the admin user.
  - Install and start `lazerwiki.service` via systemctl, and verify it comes up before reporting success.

### Choosing a port

A JVM can't bind to a privileged port (80/443, or any port below 1024) as a non-root user, and there's no way to bind as root and then drop privileges. Two options:

1. **authbind** - if you choose a port below 1024, `install.sh` sets up `authbind` (installing it via apt if it's not already present) so lazerwiki can bind that port directly while still running as the unprivileged `lazerwiki` user.
2. **Reverse proxy** - install on an unprivileged port (8080, or any port >= 1024) and put a reverse proxy (nginx, Apache, etc.) in front of it to serve 80/443. This avoids authbind entirely, and is also the natural place to terminate TLS (e.g. via certbot) rather than configuring it in lazerwiki itself. See [nginx-lazerwiki.conf.example](nginx-lazerwiki.conf.example) for a sample nginx config.

### Upgrading

Re-running `install.sh` against an existing install is not yet supported - see [TODO.md](TODO.md).

## Windows

- Run `lazerwiki.bat`.
- To run as a service.... (not yet implemented - see [TODO.md](TODO.md))
