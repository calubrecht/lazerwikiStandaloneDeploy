# TODO

## Windows setup scripts

Not yet started - `install.sh`/`lazerwiki.service` are Linux/systemd-specific. Need an equivalent for running lazerwiki as a Windows service (nssm is old/unmaintained - look for alternatives).

Candidates:
- **WinSW (Windows Service Wrapper)** - actively maintained, MIT-licensed, single self-contained `.exe` + an XML/YAML config describing the start command/working directory/env vars. Structurally close to what `lazerwiki.service` does for systemd. Likely pick.
- **Apache Commons Daemon (procrun)** - more JVM-native (understands classpath/JVM args directly), used historically by Tomcat, but fussier to configure than WinSW for this simple case.
- Avoid `New-Service`/`sc.exe` directly - they only work for executables that implement the Windows Service Control Manager protocol natively, which a plain `java -jar` invocation doesn't.

## Linux: binding privileged ports (80/443)

**Problem:** a JVM can't listen on ports below 1024 as a non-root process, and there's no way to bind as root and then drop privileges. `install.sh` currently handles this via `authbind`, or by installing on an unprivileged port behind a reverse proxy (see `nginx-lazerwiki.conf.example`).

## TLS certificate setup

`install.sh` doesn't yet set up HTTPS. Need to add a certificate step, offering a choice of:

- **Self-signed certificate** - generated locally (e.g. via `openssl`), for internal/testing use where a browser trust warning is acceptable.
- **certbot** - obtains a real, trusted certificate (Let's Encrypt), requires a public domain name and port 80 reachable for the ACME challenge, and needs a renewal mechanism (certbot's own timer/cron).

Needs a decision on where the cert terminates - directly in lazerwiki (port 443 via authbind, cert path configured in the app) vs. in a reverse proxy (nginx/Apache terminates TLS, proxies to lazerwiki on an unprivileged port - see `nginx-lazerwiki.conf.example`).

## Reinstall/upgrade support for `install.sh`

`install.sh` currently aborts outright if it detects an existing install (see the `/etc/systemd/system/lazerwiki.service` check), printing manual upgrade steps. Still need a real upgrade path:

- `cp -R` unconditionally overwrites `lazerwiki.db`, wiping existing wiki data, so a real upgrade mode can't just re-run the install steps.
- Copying jar/db files over a running service can corrupt/crash it (same inode overwritten in place) - must stop the service first.
- `systemctl start` is a no-op if the service is already active, so a changed port/config won't take effect without an explicit restart.

**Needs:**
- An `--upgrade` mode (or separate `upgrade.sh`), which stops the service before copying files, preserves/backs up `lazerwiki.db`, and uses `restart` instead of `start`.
- A set of SQL upgrade scripts (per version) to migrate `lazerwiki.db`'s schema/data on upgrade, and logic to apply the right ones in order.

## Reverse proxy: forwarded headers

The example reverse proxy config (`nginx-lazerwiki.conf.example`) sends `X-Forwarded-Proto`/`Host`/`For`, but Spring Boot's embedded Tomcat (used by this standalone jar) ignores them unless `server.forward-headers-strategy=native` (or `framework`) is set.

- Production is unaffected - it runs as a WAR in a separately-configured Tomcat that already has its own `RemoteIpValve`/proxy config.
- This standalone deployment has no such external config, so the property needs to be added explicitly (in the lazerwiki repo's properties files, not this one) for `request.getRequestURL()`/`getScheme()`/`getServerName()` to reflect the public URL instead of the literal nginx->app connection (e.g. `http://127.0.0.1:8080`).
- CORS is not a concern here since the UI and server are served from the same origin.
