# syntax=docker/dockerfile:1
FROM debian:bookworm-slim AS base

# Headless operation needs no display server, GPU, Python, or database.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates libstdc++6 libfontconfig1 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 buffsolo \
    && useradd --uid 10001 --gid buffsolo --create-home --home-dir /home/buffsolo --shell /usr/sbin/nologin buffsolo \
    && install -d -o buffsolo -g buffsolo /opt/buffsolo

ENV HOME=/home/buffsolo
WORKDIR /opt/buffsolo

FROM base AS import
ARG TARGETARCH

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl unzip \
    && rm -rf /var/lib/apt/lists/*

# Official 4.7.2 standard editor archives; SHA512 values are pinned from:
# https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/SHA512-SUMS.txt
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) godot_arch=x86_64; godot_platform=linux.64; godot_sha512=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65 ;; \
      arm64) godot_arch=arm64; godot_platform=linux.arm64; godot_sha512=dd59918da086bd49bde2f5450b5e567ff8650cbde9abbd7b8f4ca1197ff8c609baa38834666d032deafb47099078d7822279e2a0e06e5665745468f26533e7e2 ;; \
      *) printf 'Unsupported Docker target architecture: %s\n' "$TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl --fail --location --retry 3 --connect-timeout 30 \
      "https://downloads.godotengine.org/?flavor=stable&platform=${godot_platform}&slug=linux.${godot_arch}.zip&version=4.7.2" \
      --output /tmp/godot.zip; \
    printf '%s  /tmp/godot.zip\n' "$godot_sha512" | sha512sum --check --strict -; \
    unzip -q /tmp/godot.zip -d /tmp/godot; \
    install -m 755 "/tmp/godot/Godot_v4.7.2-stable_linux.${godot_arch}" /usr/local/bin/godot; \
    rm /tmp/godot.zip

COPY --chown=buffsolo:buffsolo godot/ /opt/buffsolo/godot/
COPY --chown=buffsolo:buffsolo server/ /opt/buffsolo/server/

# Generate Linux imports and the global script class cache with the runtime user.
# Dockerfile.dockerignore excludes the host's .godot directory from the context.
RUN mkdir -p /home/buffsolo/.cache/godot /home/buffsolo/.config/godot /home/buffsolo/.local/share/godot \
    && chown -R buffsolo:buffsolo /home/buffsolo
USER buffsolo:buffsolo
RUN /usr/local/bin/godot --headless --version \
    && (/usr/local/bin/godot --headless --path /opt/buffsolo/godot --editor --import > /tmp/godot-import.log 2>&1 \
        || { cat /tmp/godot-import.log; exit 1; }) \
    && cat /tmp/godot-import.log \
    && ! grep -Eq 'SCRIPT ERROR|Parse Error|ERROR:' /tmp/godot-import.log
RUN /usr/local/bin/godot --headless --path /opt/buffsolo/godot \
    --script /opt/buffsolo/server/main.gd --check-only

FROM base AS compat
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/*
COPY server/compat/getentropy_compat.c /tmp/getentropy_compat.c
RUN mkdir -p /out \
    && cc -O2 -Wall -Wextra -Werror -fPIC -shared -o /out/getentropy_compat.so /tmp/getentropy_compat.c -ldl

FROM base AS runtime
COPY --from=import /usr/local/bin/godot /usr/local/bin/godot
COPY --from=compat /out/getentropy_compat.so /usr/local/lib/buffsolo/getentropy_compat.so
# Copy the imported tree, including .godot/, rather than the unimported context.
COPY --from=import --chown=buffsolo:buffsolo /opt/buffsolo/ /opt/buffsolo/

USER buffsolo:buffsolo
EXPOSE 9080
STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/local/bin/godot", "--headless", "--path", "/opt/buffsolo/godot", "--script", "/opt/buffsolo/server/main.gd", "--"]
CMD ["--bind=0.0.0.0", "--port=9080"]
