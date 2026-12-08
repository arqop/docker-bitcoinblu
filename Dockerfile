# Bitcoin-Blu main branch, pinned to commit 4a0b326181fed75a4d7d8eeb3cc51a5322c06cb3.
FROM debian:bookworm AS build
ARG DEBIAN_FRONTEND=noninteractive
ARG BBLU_COMMIT=4a0b326181fed75a4d7d8eeb3cc51a5322c06cb3
ARG BBLU_SHA256=e26c18daca7f2669a07e207800db899d2e21467748fedb137a5290c40f0cc69a
RUN apt-get update && apt-get install -y --no-install-recommends \
    autoconf automake build-essential ca-certificates curl git libboost-dev \
    libevent-dev libsqlite3-dev libtool pkg-config python3 bison flex \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
RUN curl --fail --silent --show-error --location --retry 3 \
      "https://codeload.github.com/arqop/bitcoin-blu/tar.gz/${BBLU_COMMIT}" -o source.tar.gz \
    && echo "${BBLU_SHA256}  source.tar.gz" | sha256sum --check --strict \
    && mkdir source && tar -xzf source.tar.gz --strip-components=1 -C source \
    && rm source.tar.gz
# Berkeley DB 4.8 is built solely to retain legacy wallet.dat compatibility.
RUN curl --fail --silent --show-error --location --retry 3 \
      https://download.oracle.com/berkeley-db/db-4.8.30.NC.tar.gz -o /tmp/bdb.tar.gz \
    && echo "12edc0df75bf9abd7f82f821795bcee50f42cb2e5f76a6a281b85732798364ef  /tmp/bdb.tar.gz" | sha256sum --check --strict \
    && mkdir /tmp/bdb && tar -xzf /tmp/bdb.tar.gz -C /tmp/bdb --strip-components=1 \
    && sed -i 's/__atomic_compare_exchange/__atomic_compare_exchange_db/g; s/atomic_init/atomic_init_db/g' /tmp/bdb/dbinc/atomic.h \
    && sed -i 's/atomic_init/atomic_init_db/g' /tmp/bdb/mp/mp_region.c /tmp/bdb/mp/mp_mvcc.c /tmp/bdb/mp/mp_fget.c /tmp/bdb/mutex/mut_method.c /tmp/bdb/mutex/mut_tas.c \
    && cd /tmp/bdb/build_unix && ../dist/configure --prefix=/opt/bdb --enable-cxx --disable-shared --disable-replication --with-pic \
    && make -j"$(nproc)" libdb_cxx-4.8.a libdb-4.8.a \
    && make install_include install_lib && rm -rf /tmp/bdb /tmp/bdb.tar.gz
WORKDIR /src/source
RUN ./autogen.sh \
    && ./configure --without-gui --disable-tests --disable-bench --enable-wallet \
       --with-bdb=/opt/bdb --with-sqlite=yes --without-miniupnpc \
       CPPFLAGS="-I/opt/bdb/include" LDFLAGS="-L/opt/bdb/lib" \
    && make -j"$(nproc)" -C src bitcoinblu-d bitcoinblu-cli \
    && install -Dm755 src/bitcoinblu-d /out/bin/bitcoinblu-d \
    && install -Dm755 src/bitcoinblu-cli /out/bin/bitcoinblu-cli \
    && mkdir -p /out/lib \
    && ldd /out/bin/bitcoinblu-d /out/bin/bitcoinblu-cli > /tmp/ldd.out \
    && awk '$1 ~ /^lib(boost_|event|sqlite3|ssl[.]|crypto[.])/ { if ($2 == "=>") print $3; else print $1 }' /tmp/ldd.out | grep '^/' | sort -u | xargs -r cp -L -t /out/lib

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates gosu libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 --user-group --shell /usr/sbin/nologin bitcoinblu
COPY --from=build /out/bin/ /usr/local/bin/
COPY --from=build /out/lib/ /usr/local/lib/bitcoinblu/
RUN echo /usr/local/lib/bitcoinblu > /etc/ld.so.conf.d/bitcoinblu.conf && ldconfig \
    && ! ldd /usr/local/bin/bitcoinblu-d /usr/local/bin/bitcoinblu-cli | grep -F 'not found'
COPY --chmod=0755 docker-entrypoint.sh /usr/local/bin/
ENV HOME=/home/bitcoinblu BBLU_DATA_DIR=/home/bitcoinblu/.bitcoin-blu BBLU_P2P_PORT=8343 BBLU_RPC_PORT=8342
USER bitcoinblu
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
LABEL org.opencontainers.image.source="https://github.com/arqop/docker-bitcoinblu" \
      org.opencontainers.image.revision="4a0b326181fed75a4d7d8eeb3cc51a5322c06cb3" \
      org.opencontainers.image.version="28.3.2"
CMD ["bitcoinblu-d", "-daemon=0", "-printtoconsole"]
