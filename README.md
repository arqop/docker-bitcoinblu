# Bitcoin-Blu Core container image

[![Image build](https://github.com/arqop/docker-bitcoinblu/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-bitcoinblu/actions/workflows/publish.yml)

This repository builds a Linux amd64 container for the existing Bitcoin-Blu Core daemon. The source is pinned to commit `4a0b326181fed75a4d7d8eeb3cc51a5322c06cb3` in the ARQOP fork [https://github.com/arqop/bitcoin-blu](https://github.com/arqop/bitcoin-blu). The Dockerfile verifies upstream build inputs by checksum where applicable.

- Image: `ghcr.io/arqop/bitcoinblu:v28.3.2`
- Source fork: https://github.com/arqop/bitcoin-blu
- Source commit: `4a0b326181fed75a4d7d8eeb3cc51a5322c06cb3`

Bitcoin-Blu v28.3.2 is built from the pinned ARQOP fork commit. Its existing data directory and wallet must be preserved during migration.

## Compose

The sample Compose file publishes the P2P port only. RPC remains private on a dedicated Docker bridge. The daemon uses a bind-mounted data directory, outside the image. Copy the existing chain and wallet data into `./bitcoinblu-data` before startup when migrating an existing node. Set ownership to UID/GID 1000 where needed.

```sh
mkdir -p bitcoinblu-data
docker compose up -d
```

GitHub Actions builds on pushes to `main` and publishes an immutable version tag when a `v*` Git tag is pushed.
