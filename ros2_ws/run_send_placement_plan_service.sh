#!/bin/bash
# Isaac Sim PC(MSI2)에서 send_placement_plan_service를 띄우는 헬퍼.
# 사용법: bash run_send_placement_plan_service.sh
set -e
cd "$(dirname "$0")"
source /opt/ros/humble/setup.bash
source install/setup.bash
ros2 run cart2trunk_bridge send_placement_plan_service \
  --ros-args --params-file src/cart2trunk_bridge/config/send_placement_plan_service.params.yaml
