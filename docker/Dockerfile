FROM ubuntu:24.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  bc bison build-essential ccache curl flex g++-multilib gcc-multilib git git-lfs gnupg gperf \
  imagemagick lib32readline-dev lib32z1-dev libelf-dev liblz4-tool lz4 libsdl1.2-dev libssl-dev \
  libxml2 libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc zip unzip zlib1g-dev \
  python3 python-is-python3 ca-certificates locales fontconfig procps cpio file openssl \
 && locale-gen en_US.UTF-8 && rm -rf /var/lib/apt/lists/*
# match host uid so outputs are not root-owned
RUN userdel -r ubuntu 2>/dev/null; useradd -m -u 1000 -s /bin/bash builder
ENV LANG=en_US.UTF-8 USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache CCACHE_DIR=/ccache
USER builder
