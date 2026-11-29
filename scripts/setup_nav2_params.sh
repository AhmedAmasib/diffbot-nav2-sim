#!/usr/bin/env bash
# Copies the stock nav2_params.yaml from your installed ROS distro and adapts it to this robot.
# Doing it this way keeps the file correct for whatever Nav2 version you have installed.
set -euo pipefail

SRC="$(ros2 pkg prefix nav2_bringup)/share/nav2_bringup/params/nav2_params.yaml"
DST="$(dirname "$0")/../config/nav2_params.yaml"

cp "$SRC" "$DST"

# Our robot's root frame is base_link (stock file uses base_footprint in a few places)
sed -i 's/base_footprint/base_link/g' "$DST"
# Footprint radius: chassis half-diagonal is ~0.18 m
sed -i 's/robot_radius: 0.22/robot_radius: 0.18/g' "$DST"

echo "Wrote $DST"
echo "Rebuild (colcon build --symlink-install) or just re-source if you built with --symlink-install."
