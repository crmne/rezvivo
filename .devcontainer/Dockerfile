# Build tools for REZVIVO's Linux build: Free Pascal plus the system
# libraries Castle Game Engine and REZVIVO link or load at run time.
# The checkout is mounted at run time; the pinned engine fork is fetched
# by tools/linux/build.sh into /cache, which persists between builds.
FROM debian:trixie

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      fpc git git-lfs python3 ca-certificates make binutils file \
      libgtk-3-dev libgl-dev libegl-dev libx11-dev libxxf86vm-dev libxrandr-dev \
      libopenal-dev libfreetype-dev libvorbis-dev libogg-dev libpng-dev zlib1g-dev \
      libsqlite3-dev libssl-dev libusb-1.0-0-dev libdbus-1-dev \
      xvfb xauth mesa-utils libgl1-mesa-dri \
    && rm -rf /var/lib/apt/lists/*

VOLUME /cache
