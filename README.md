# cetrafs apt repository

The source of https://cetrafs.com/apt-registry, the signed apt repository
for [cetrafs](https://github.com/cetrafs/cetrafs) and its
[Proxmox plugin](https://github.com/cetrafs/cetrafs-proxmox).

Nothing generated is committed here. The GitHub releases of those two
projects are the only source of truth: `.github/workflows/publish.yml`
downloads every `.deb` they carry, builds the repository with `build.sh`,
signs it and deploys it to GitHub Pages. A cetrafs release starts it, it
can be started by hand, and it runs once a day (stopping early when
nothing changed).

## Install

```sh
sudo curl -fsSL https://cetrafs.com/apt-registry/cetrafs.asc -o /etc/apt/keyrings/cetrafs.asc
echo "deb [signed-by=/etc/apt/keyrings/cetrafs.asc] https://cetrafs.com/apt-registry trixie main" \
  | sudo tee /etc/apt/sources.list.d/cetrafs.list
sudo apt update
sudo apt install cetrafs-dkms cetrafs-tools
```

Signing key: `55B3 4570 3869 995C B9BE 8FD7 3891 1A78 339C 4A37`
(`cetrafs.asc` in this repository).
