#!/bin/bash
# Isaac Sim PC(MSI2)에서 isaac_task_runner.py를 띄우는 헬퍼.
# 먼저 `source scripts/env.sh`로 ROS_DOMAIN_ID/ROS_DISCOVERY_SERVER/
# ISAAC_SIM_ROS2_BRIDGE_DIR/ISAAC_SIM_PYTHON_SH를 설정해둔 상태여야 한다.
#
# 사용법:
#   STAGE=4 HEADLESS=0 bash scripts/run_isaac_task_runner.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

: "${ISAAC_SIM_PYTHON_SH:?scripts/env.sh를 먼저 source하세요 (ISAAC_SIM_PYTHON_SH가 비어있습니다)}"
: "${STAGE:=4}"
: "${HEADLESS:=0}"
export STAGE
export HEADLESS

cd "${REPO_ROOT}/simulation"
exec "$ISAAC_SIM_PYTHON_SH" isaac_task_runner.py
