# Putting an app on a server

A qiqlet app is one file. It needs nothing installed on the server: no qiq, no runtime, no packages. This guide runs the [blog example](examples/blog) on a Linux server, with systemd to keep it running and Caddy for HTTPS. For your own app, use its name instead of `blog`.

You need:

- A server with Ubuntu 24.04 or Debian 13, that you can log in to and use `sudo` on.
- A domain, here `blog.example.com`, whose DNS record points to the server.
- Ports 80 and 443 open, in the server's firewall and your provider's.

## 1. Get the app ready

Three things matter in the code:

```qiq
app->embedded("/static", embed_files("public"));    // the files go in the program
app->serve("127.0.0.1:8080", trustProxy: true);     // only Caddy can connect
```

- **Embed static files**, so there's only one file to copy.
- **Listen on 127.0.0.1**, so browsers can't go around Caddy. `trustProxy` is only safe if they can't.
- **Set `trustProxy`**, so the app knows each visitor's address, and that they use HTTPS. Without it, all visitors share one login limit, and the session cookie isn't kept to HTTPS.

The blog does all three. Build it on your own computer, and copy it to the server:

```sh
cd examples/blog
qiq build main.qiq -o blog
scp blog you@blog.example.com:
```

For a server with an ARM processor, add `--target linux/arm64`. `uname -m` on the server says `aarch64` if it has one.

## 2. Run it with systemd

The rest is on the server. Put the program in place:

```sh
sudo install -m 755 blog /usr/local/bin/blog
```

Settings that are secret go in a file that only root can read. Create it, and put your own password in it:

```sh
sudo install -m 600 /dev/null /etc/blog.env
echo 'BLOG_PASSWORD="something long"' | sudo tee /etc/blog.env > /dev/null
```

Then tell systemd about the app, in `/etc/systemd/system/blog.service`:

```ini
[Unit]
Description=Blog
After=network.target

[Service]
ExecStart=/usr/local/bin/blog
EnvironmentFile=/etc/blog.env
Restart=always
RestartSec=1

# A user of its own, which can only write to /var/lib/blog.
DynamicUser=yes
StateDirectory=blog
WorkingDirectory=/var/lib/blog

[Install]
WantedBy=multi-user.target
```

Start it, now and whenever the server starts:

```sh
sudo systemctl daemon-reload
sudo systemctl enable --now blog
curl -I http://127.0.0.1:8080/
```

`curl` should say `200 OK`. If it doesn't, the log says why:

```sh
sudo journalctl -u blog -n 50 --no-pager
```

## 3. Add HTTPS with Caddy

Caddy gets a certificate for your domain by itself, and renews it.

```sh
sudo apt-get update
sudo apt-get install -y caddy
```

Replace what's in `/etc/caddy/Caddyfile` with this:

```caddy
blog.example.com {
	encode zstd gzip
	reverse_proxy 127.0.0.1:8080 {
		lb_try_duration 5s
	}
}
```

`encode` compresses pages. `lb_try_duration` makes requests wait while the app restarts, instead of failing.

```sh
sudo systemctl restart caddy
```

The blog is now at `https://blog.example.com`. Log in at `/login`.

## Updating

Copy the new program to the server as before, then:

```sh
sudo install -m 755 blog /usr/local/bin/blog
sudo systemctl restart blog
```

The app finishes the requests it's working on before it stops. To be able to go back, keep a copy of the old program.

## Backups

Everything the blog knows is in `/var/lib/blog/blog.db`. Don't copy that file while the app runs, since the copy could be incomplete. SQLite can make a proper one:

```sh
sudo apt-get install -y sqlite3
sudo sqlite3 /var/lib/blog/blog.db ".backup '/root/blog-backup.db'"
```

Keep backups somewhere other than the server.

## With nginx instead

If the server already has nginx, use this in place of Caddy, and get a certificate with [certbot](https://certbot.eff.org):

```nginx
server {
    listen 80;
    server_name blog.example.com;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

All three headers matter. Without `Host`, forms get a 403 from `csrf_protection`.
