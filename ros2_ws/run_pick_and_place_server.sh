#!/bin/bash
# Isaac Sim PC(MSI2)에서 pick_and_place_action_server를 띄우는 헬퍼.
# 사용법: bash run_pick_and_place_server.sh
set -e
cd "$(dirname "$0")"
source /opt/ros/humble/setup.bash
source install/setup.bash
ros2 run cart2trunk_bridge pick_and_place_action_server
