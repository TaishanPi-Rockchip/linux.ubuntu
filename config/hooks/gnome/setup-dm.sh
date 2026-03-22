#!/bin/bash
set -e

usermod -aG video gdm || true
systemctl enable gdm3 || systemctl enable gdm || true
