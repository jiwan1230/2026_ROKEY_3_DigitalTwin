#!/usr/bin/env bash
# clone 직후 1회 실행하는 스크립트.
#
# 이 리포 안의 몇몇 파일(URDF의 mesh 경로, ROS2 액션/서비스 서버 설정 yaml)은
# 원래 개발 PC의 절대경로(/home/rokey/cobot3_ws/isaacpjt/...)를 그대로 담고 있다.
# 코드 로직은 건드리지 않고, 그 문자열들만 지금 이 리포가 실제로 clone된 경로로
# 치환한다. 이미 치환된 파일은 대상 문자열이 더 이상 없으므로 다시 실행해도
# 안전하다(idempotent).
#
# Isaac Sim 설치 경로(ISAAC_SIM_ROS2_BRIDGE_DIR)는 clone 위치와 무관하게 PC마다
# 다르므로 여기서 자동으로 고치지 않는다 - simulation/isaac_task_runner.py가
# 이미 그 값을 환경변수로 오버라이드할 수 있게 되어 있으니, 실행 전에
# `export ISAAC_SIM_ROS2_BRIDGE_DIR=...`로 지정하면 된다(README 참고).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

OLD_M0609_DIR="/home/rokey/cobot3_ws/isaacpjt/M0609"
NEW_M0609_DIR="${REPO_ROOT}/robot"

OLD_CART2TRUNK_DIR="/home/rokey/cobot3_ws/isaacpjt/Cart2Trunk"
NEW_CART2TRUNK_DIR="${REPO_ROOT}/simulation"

echo "리포 경로: ${REPO_ROOT}"
echo "치환: ${OLD_M0609_DIR} -> ${NEW_M0609_DIR}"
echo "치환: ${OLD_CART2TRUNK_DIR} -> ${NEW_CART2TRUNK_DIR}"
echo

patch_file() {
    local file="$1"
    local old="$2"
    local new="$3"
    if [ ! -f "$file" ]; then
        echo "  건너뜀(파일 없음): $file"
        return
    fi
    if grep -qF "$old" "$file"; then
        # 경로 안에 sed 구분자(/)가 들어가므로 구분자를 |로 사용
        sed -i "s|${old}|${new}|g" "$file"
        echo "  치환됨: $file"
    else
        echo "  변경 없음(이미 치환됨 또는 해당 없음): $file"
    fi
}

echo "[1/2] robot/ URDF mesh 경로 치환"
patch_file "${REPO_ROOT}/robot/doosan-robot2/urdf/m0609_isaac_sim.urdf" \
    "$OLD_M0609_DIR" "$NEW_M0609_DIR"

echo
echo "[2/2] ros2_ws 액션/서비스 서버 설정(yaml) 경로 치환"
for f in \
    "${REPO_ROOT}/ros2_ws/src/cart2trunk_bridge/config/cart_scan_server.params.yaml" \
    "${REPO_ROOT}/ros2_ws/src/cart2trunk_bridge/config/trunk_scan_server.params.yaml" \
    "${REPO_ROOT}/ros2_ws/src/cart2trunk_bridge/config/send_placement_plan_service.params.yaml"
do
    patch_file "$f" "$OLD_CART2TRUNK_DIR" "$NEW_CART2TRUNK_DIR"
done

echo
echo "완료. 아직 남아있는 하드코딩 경로가 있는지 최종 점검:"
# .collect.mapping.json은 Omniverse Collect 기능이 남긴 출처 기록용 메타데이터일 뿐,
# Isaac Sim이 로딩 시점에 읽지 않는다 - 안에 옛 경로가 남아있어도 동작에 영향 없음.
LEFTOVER=$(grep -rl "$OLD_M0609_DIR" "${REPO_ROOT}/robot" "${REPO_ROOT}/ros2_ws" 2>/dev/null | grep -v '\.collect\.mapping\.json$' || true)
LEFTOVER+=$'\n'$(grep -rl "$OLD_CART2TRUNK_DIR" "${REPO_ROOT}/simulation" "${REPO_ROOT}/ros2_ws" 2>/dev/null || true)
LEFTOVER=$(echo "$LEFTOVER" | sed '/^$/d')
if [ -n "$LEFTOVER" ]; then
    echo "  다음 파일에 여전히 옛 경로가 남아있습니다(수동 확인 필요):"
    echo "$LEFTOVER" | sed 's/^/    /'
else
    echo "  이상 없음 (기능에 영향 없는 .collect.mapping.json 메타데이터 제외)."
fi
echo "setup_paths.sh 완료."
