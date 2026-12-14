ARG FOLDSEEK_VERSION
FROM ghcr.io/steineggerlab/foldseek:${FOLDSEEK_VERSION}
RUN apt-get update \
 && apt-get install -y procps \
 && rm -rf /var/lib/apt/lists/*

ENTRYPOINT [ "" ]