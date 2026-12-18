FROM ubuntu:24.04

RUN export DEBIAN_FRONTEND=noninteractive && \
  apt-get -o Acquire::Retries=3 update && \
  apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
  openjdk-17-jdk-headless ca-certificates curl git python3-venv cmake ninja-build g++ swig unzip libgl-dev \
  libxkbcommon-dev libxkbcommon-x11-0 libxcb-cursor0 libfontconfig1 libdbus-1-3 \
  libpulse0 libegl-dev libvulkan-dev libx11-xcb1 libsm6 libice6 libssl-dev libgit2-dev liblua5.4-dev libreadline-dev libsqlite3-dev \
  libglib2.0-0t64 libharfbuzz0b libxrender1 libxext6 libicu74 libxcb-icccm4 libxcb-keysyms1 libxcb-xkb1
