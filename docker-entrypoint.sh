#!/bin/sh
set -eu
DATA_DIR=${BBLU_DATA_DIR:-/home/bitcoinblu/.bitcoinblu}
CONF="$DATA_DIR/bitcoinblu.conf"
mkdir -p "$DATA_DIR"
if [ ! -e "$CONF" ]; then
  RPC_USER="bblu_$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
  RPC_PASS="$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')"
  umask 077
  {
    printf 'server=1\n'
    printf 'daemon=0\n'
    printf 'listen=1\n'
    printf 'port=%s\n' "${BBLU_P2P_PORT:-8343}"
    printf 'rpcport=%s\n' "${BBLU_RPC_PORT:-8342}"
    printf 'rpcbind=127.0.0.1\n'
    printf 'rpcbind=%s\n' "${BBLU_RPC_BIND:-10.240.46.2}"
    printf 'rpcallowip=127.0.0.1\n'
    printf 'rpcallowip=%s\n' "${BBLU_RPC_ALLOW_IP:-10.240.46.0/24}"
    printf 'rpcuser=%s\n' "$RPC_USER"
    printf 'rpcpassword=%s\n' "$RPC_PASS"
  } > "$CONF"
  chmod 600 "$CONF"
fi
exec "$@"
