# User documentation

## What the stack provides

| Service     | What it does                                                    |
|-------------|-----------------------------------------------------------------|
| `nginx`     | Web server. The only door to the site: `https://hkonte.42.fr`. |
| `wordpress` | The WordPress site itself (PHP).                                |
| `mariadb`   | The database where posts, pages and users are stored.           |

Everything else (php-fpm, MariaDB ports) is private to the internal Docker network.

## Start and stop

From the project root:

| Command      | Effect                                                   |
|--------------|----------------------------------------------------------|
| `make`       | Build images (first time) and start all services         |
| `make stop`  | Pause the services (data and containers kept)            |
| `make start` | Resume after `make stop`                                 |
| `make down`  | Stop and remove containers (data kept on disk)           |
| `make clean` | `down` + remove images and Docker volumes (host data kept)|
| `make fclean`| `clean` + delete all site and database data              |

The first `make` takes a few minutes (packages download, WordPress install).

## Access the website and the admin panel

1. Make sure `hkonte.42.fr` resolves to the machine running the stack:
   `echo "127.0.0.1 hkonte.42.fr" | sudo tee -a /etc/hosts`
2. Website: https://hkonte.42.fr
3. Administration panel: https://hkonte.42.fr/wp-admin

The certificate is self-signed, so the browser shows a warning the first time:
choose *Advanced → Proceed*.

## Credentials

Nothing sensitive is stored in Git. Credentials live in two git-ignored places:

- `srcs/.env` – user names, domain, database name (no passwords).
  Created from `srcs/.env.example` on first `make`.
- `secrets/` – passwords, generated randomly on first `make`:
  - `credentials.txt` – `WP_ADMIN_PASSWORD` (WordPress administrator `hkonte`) and
    `WP_USER_PASSWORD` (second user `guest`, role *author*)
  - `db_password.txt` – password of the database user `wpuser`
  - `db_root_password.txt` – MariaDB root password

To log into WordPress, use the user name from `srcs/.env` (`WP_ADMIN_USER`) and the
password from `secrets/credentials.txt`.

To change a password: edit the file in `secrets/`, then run `make fclean && make`
(the stack is re-initialised with the new values). To change only the WordPress
password without losing data, use the admin panel instead.

## Check that everything runs

```sh
make ps        # all three containers must show "Up"
make logs      # live logs of all services (Ctrl-C to quit)
curl -k https://hkonte.42.fr -o /dev/null -w '%{http_code}\n'   # expect 200
```

Individual checks:

```sh
docker logs nginx
docker logs wordpress
docker logs mariadb
docker exec mariadb mariadb -u wpuser -p"$(cat secrets/db_password.txt)" -e 'SHOW DATABASES;'
```

If a container is not `Up`, read its log; the most common cause is a missing file in
`secrets/` or `srcs/.env`, or the `/home/hkonte/data` directory not being writable.
