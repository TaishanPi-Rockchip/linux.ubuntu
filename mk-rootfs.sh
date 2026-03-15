#!/bin/bash -e

RELEASE=${RELEASE:-noble}
ARCH=${ARCH:-arm64}

./mk-rootfs-noble.sh
