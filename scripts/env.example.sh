# 이 PC에서 Cart2Trunk 관련 터미널을 열 때마다 매번 반복 입력하던 환경변수들을
# 한 곳에 모은 템플릿. 아래처럼 1회 복사한 뒤 이 PC(MSI1/MSI2) 값에 맞게 채우고,
# 이후로는 터미널마다 이 파일 하나만 source하면 된다.
#
#   cp scripts/env.example.sh scripts/env.sh
#   (scripts/env.sh를 이 PC 값으로 수정)
#   source scripts/env.sh
#
# scripts/env.sh는 .gitignore에 이미 포함되어 있어 커밋되지 않는다 - PC마다
# 값이 다르기 때문(홈 디렉터리, Isaac Sim 설치 위치, MSI2 IP 등).

# 두 PC(MSI1/MSI2) 공통 - 반드시 동일한 값이어야 서로 통신됨
export ROS_DOMAIN_ID=141

# ROS_DISCOVERY_SERVER: 실제 2대(MSI1/MSI2)로 나눠서 쓸 때만 설정한다 - 그리고
# 반드시 MSI2에서 `fastdds discovery -i 0 -l <MSI2 IP> -p 11811`를 먼저
# 띄워둬야 한다. 이 값이 설정된 채로 그 Discovery Server가 실제로 안 떠있으면,
# ROS_DOMAIN_ID가 똑같아도 노드들이 서로를 못 찾는다(실측 확인 - "액션 서버에
# 연결할 수 없습니다" 에러의 실제 원인이었음). 한 PC에서 혼자 테스트할 때는
# 아래 줄을 주석 처리해서 기본 멀티캐스트 탐색을 쓰는 게 훨씬 간단하고 안전하다.
# export ROS_DISCOVERY_SERVER="10.10.0.2:11811"   # MSI2(Discovery Server 실행 PC)의 IP:포트로 수정

# UI PC(MSI1)의 web/backend가 ros2_ws를 찾을 때 쓰는 경로 - 이 리포를 clone한
# 위치 기준 기본값이 이미 코드에 들어있어(web/backend/robot_bridge.py) 보통은
# 안 건드려도 되지만, ros2_ws를 다른 위치에 따로 build했다면 여기서 덮어쓴다.
# export CART2TRUNK_ROS2_WS_SETUP=/path/to/cart2trunk_deploy/ros2_ws/install/setup.bash

# Isaac Sim PC(MSI2) 전용 - Isaac Sim 설치 위치에 맞게 수정
# (isaac_task_runner.py가 이 값으로 Isaac Sim 번들 rclpy를 찾는다)
export ISAAC_SIM_ROS2_BRIDGE_DIR="/home/$(whoami)/dev_ws/isaac_sim/isaacsim/_build/linux-x86_64/release/exts/isaacsim.ros2.bridge/humble"
# Isaac Sim 번들 python.sh 경로 (run_isaac_task_runner.sh가 사용)
export ISAAC_SIM_PYTHON_SH="/home/$(whoami)/dev_ws/isaac_sim/isaacsim/_build/linux-x86_64/release/python.sh"
