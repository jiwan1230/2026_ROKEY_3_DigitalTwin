# Cart2Trunk

Isaac Sim 기반 "카트 → 트렁크" 적재 시뮬레이션. 카트/트렁크 스캔 → 배치 계획 → 승인 → M0609 로봇 Pick & Place까지 전체 플로우를 Web UI로 조작한다.

이 리포는 **PC 2대(MSI1=UI, MSI2=Isaac Sim/로봇 실행)** 구성을 기준으로 하며, `git clone` 후 아래 절차만 따르면 동작하도록 정리되어 있다.

## 리포 구조

```
├── simulation/        # Isaac Sim 쪽 전부. isaac_task_runner.py가 진입점(python.sh로 직접 실행, ros2 run 아님)
│   ├── isaac_task_runner.py
│   ├── 90.export_trunk_map_holonomic.py   # 트렁크 스캔 후처리, 여전히 subprocess로 호출됨
│   ├── algorism/        # 배치 계획 알고리즘 (수정 금지 - 여러 곳에서 import)
│   ├── perception/      # multiview_scan.py 등 카트 스캔 박스 검출 (별도 venv)
│   ├── assets/          # 씬에 로드되는 usdz 자산
│   └── tests/
├── robot/              # M0609 팔 + vgp20 흡착 그리퍼 + 카메라 자산 (원본 738MB에서 실사용분만 정리, ~90MB)
├── ros2_ws/             # ROS2 워크스페이스 - 액션/서비스 서버 4개(cart2trunk_bridge), 메시지 정의(cart2trunk_interfaces)
└── web/
    ├── backend/          # Flask - ros2 CLI를 subprocess로 호출해 로봇 트리거
    └── frontend/         # React + Vite UI
```

`simulation/`과 `robot/`은 형제 디렉토리 관계를 유지해야 한다(`isaac_task_runner.py`가 상대경로로 `robot/`을 찾음).

## 최초 설치 (PC마다 1회)

### 공통 (MSI1, MSI2 모두)

```bash
sudo apt install -y python3-venv python3-colcon-common-extensions
sudo rosdep init   # 이미 했다면 생략
rosdep update
```

ROS2 Humble(`ros-humble-desktop`)이 설치되어 있어야 한다.

### MSI2 (Isaac Sim / 로봇 실행 PC)

```bash
git clone <이 리포 URL> ~/cart2trunk_deploy
cd ~/cart2trunk_deploy
bash scripts/setup_paths.sh          # 하드코딩된 경로를 이 clone 위치로 일괄 치환

source /opt/ros/humble/setup.bash    # 매 새 셸마다 필요(~/.bashrc에 넣어두면 편함) - 안 하면 rosdep/colcon이 "ROS_DISTRO is not set"으로 실패함
cd ros2_ws
rosdep install --from-paths src --ignore-src -r -y
colcon build --symlink-install

cd ../simulation/perception
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
deactivate
```

Isaac Sim이 설치되어 있어야 한다(NVIDIA GPU 필요). 설치 경로는 `scripts/env.example.sh`를 `scripts/env.sh`로 복사해 이 PC의 실제 경로로 채운다(`ISAAC_SIM_ROS2_BRIDGE_DIR`, `ISAAC_SIM_PYTHON_SH`).

### MSI1 (UI PC)

```bash
git clone <이 리포 URL> ~/cart2trunk_deploy
cd ~/cart2trunk_deploy
bash scripts/setup_paths.sh

source /opt/ros/humble/setup.bash    # 매 새 셸마다 필요(~/.bashrc에 넣어두면 편함) - 안 하면 rosdep/colcon이 "ROS_DISTRO is not set"으로 실패함
# ros2 CLI로 액션 클라이언트를 subprocess 호출하므로 이쪽에도 colcon build 필요
cd ros2_ws
rosdep install --from-paths src --ignore-src -r -y
colcon build --symlink-install

cd ../web/backend
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
deactivate

cd ../frontend
npm install   # Node.js 20.x 필요, 아래 트러블슈팅 참고
```

`scripts/env.example.sh`도 MSI1용으로 `scripts/env.sh`에 복사해 `ROS_DOMAIN_ID`/`ROS_DISCOVERY_SERVER`를 채운다(MSI2와 동일한 값이어야 함).

## 네트워킹

- 두 PC가 같은 `ROS_DOMAIN_ID`를 쓰고, `ROS_DISCOVERY_SERVER`로 MSI2를 가리켜야 서로 통신된다. `scripts/env.sh` 한 곳에서만 관리한다(터미널마다 따로 export할 필요 없이 매 터미널에서 `source scripts/env.sh` 한 줄만 실행).
- Fast-DDS Discovery Server는 ROS2 Humble에 포함되어 있어 별도 설치가 필요 없다.
- **`ROS_DISCOVERY_SERVER`를 설정해뒀는데 그 주소에 실제 Discovery Server가 안 떠있으면, `ROS_DOMAIN_ID`가 모든 프로세스에서 똑같아도 액션 서버를 서로 못 찾는다** (실측 확인 - "액션 서버에 연결할 수 없습니다" 에러의 실제 원인이었음). 한 PC에서 전체 플로우를 테스트할 때는 `scripts/env.sh`에서 이 줄을 주석 처리하고 기본 멀티캐스트 탐색을 쓰는 게 훨씬 간단하다 - 아래 "한 PC에서 전체 플로우 테스트" 참고.
- 프론트엔드가 MSI2의 카메라 스트림(`web_video_server`)에 직접 접속하는 부분은 `web/frontend/.env.example`을 `.env.local`로 복사해 `VITE_MSI2_HOST`를 MSI2 실제 IP로 채운다.

## 실행 순서 (매번, 2대로 나눠서)

각 터미널에서 먼저 `source scripts/env.sh`.

**MSI2 (총 5개 터미널)**
```bash
# 터미널 1 - Discovery Server (계속 켜둘 것)
fastdds discovery -i 0 -l <MSI2 IP> -p 11811

# 터미널 2 - Isaac Sim 시뮬레이션 러너 ("isaac_task_runner ready" 뜰 때까지 대기, 1~2분)
bash scripts/run_isaac_task_runner.sh

# 터미널 3~5 - 액션/서비스 서버 (isaac_task_runner.py 완전히 뜨기 전에 먼저 띄워도 무방)
cd ros2_ws
bash run_cart_scan_server.sh
bash run_trunk_scan_server.sh
bash run_pick_and_place_server.sh
bash run_send_placement_plan_service.sh
```
`... 준비 완료 (/cart2trunk/...)` 로그가 각 터미널에 뜨면 성공.

**MSI1**
```bash
# 터미널 1
cd web/backend && source venv/bin/activate
python app.py

# 터미널 2
cd web/frontend
npm run dev
```
브라우저에서 `http://localhost:5173` 접속.

## 한 PC에서 전체 플로우 테스트

Isaac Sim이 설치된 PC 한 대에서 전체 플로우(스캔→계획→승인→Pick&Place)를 혼자 테스트할 때는 두 PC로 나눌 필요 없이 아래 순서로 터미널 7개만 열면 된다(실측 검증 완료 - 트렁크 스캔/카트 스캔/계획/승인/전송까지 end-to-end 성공 확인). `ROS_DISCOVERY_SERVER`는 설정하지 말 것(위 네트워킹 항목 참고).

```bash
# 터미널 1 - Isaac Sim
cd ~/cart2trunk_deploy
export DISPLAY=:1   # GUI로 볼 때. HEADLESS=1이면 안 써도 됨
export ROS_DOMAIN_ID=141
unset ROS_DISCOVERY_SERVER
export ISAAC_SIM_ROS2_BRIDGE_DIR="$HOME/dev_ws/isaac_sim/isaacsim/_build/linux-x86_64/release/exts/isaacsim.ros2.bridge/humble"
export ISAAC_SIM_PYTHON_SH="$HOME/dev_ws/isaac_sim/isaacsim/_build/linux-x86_64/release/python.sh"
export STAGE=4
export HEADLESS=0   # 화면 없이 빠르게 테스트만 하려면 1
bash scripts/run_isaac_task_runner.sh
```
```bash
# 터미널 2~5 - ROS2 서버 4개 (각자 새 터미널)
cd ~/cart2trunk_deploy/ros2_ws
source /opt/ros/humble/setup.bash && source install/setup.bash
export ROS_DOMAIN_ID=141; unset ROS_DISCOVERY_SERVER
bash run_cart_scan_server.sh                 # 터미널 2
bash run_trunk_scan_server.sh                # 터미널 3
bash run_pick_and_place_server.sh            # 터미널 4
bash run_send_placement_plan_service.sh      # 터미널 5
```
```bash
# 터미널 6 - 웹 백엔드
cd ~/cart2trunk_deploy/web/backend
export ROS_DOMAIN_ID=141; unset ROS_DISCOVERY_SERVER
source venv/bin/activate
python app.py
```
```bash
# 터미널 7 - 웹 프론트엔드
cd ~/cart2trunk_deploy/web/frontend
npm run dev
```
브라우저에서 `http://localhost:5173`.

## 알려진 이슈 (원본 cobot3_ws부터 있던 특성, 포팅 버그 아님)

- **Pick & Place 중 IK가 가끔 발산한다.** `isaac_task_runner.py` 자체 주석에 "RMPflow가 가끔 목표에서 크게 벗어난 채 멈추는 현상 - 버그 아님, 알려진 특성"이라고 명시돼 있다. 팔이 이상한 자세로 멈추면 `[일시정지]` 로그와 함께 그 자세 그대로 대기한다 - GUI에서 카메라를 돌려 확인한 뒤, 그 터미널(Isaac Sim)만 Ctrl+C로 끄고 다시 띄워서 재시도하면 된다(같은 세션에서 같은 스캔 태스크를 두 번 부르면 조명 prim의 xformOp 중복으로 별도 에러가 나므로, 재시도할 땐 Isaac Sim을 새로 띄우는 게 안전하다).
- 픽업 순서는 `algorism/06_loading_order_decision.py`가 `rests_on_id`(카트 적층 관계)를 이미 고려해서 계산한다 - 위에 뭔가 얹혀 있는 박스를 먼저 집는 순서는 나오지 않는다.

## 트러블슈팅

**Node.js 버전 충돌 (`libnode-dev`/`libnode72`)**
```bash
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs
node --version   # v20.x 확인

# 이미 설치돼 있던 옛 libnode와 충돌하면:
sudo dpkg --configure -a
sudo apt-get remove --purge -y libnode-dev libnode72
sudo apt --fix-broken install -y
sudo apt-get install -y nodejs

# node_modules에 옛 Node로 받은 패키지가 섞였을 수 있으므로 재설치
cd web/frontend
rm -rf node_modules package-lock.json
npm install
```

**`setup_paths.sh` 실행 후에도 남은 경로가 있다는 경고가 뜰 때**: `.collect.mapping.json`(Omniverse Collect 기능이 남긴 출처 기록용 메타데이터) 관련이면 무시해도 된다 - Isaac Sim이 로딩 시점에 읽지 않는 파일이다. 그 외 파일이 걸리면 실제로 확인이 필요하다.

**`web/frontend`에서 `npm install` 시 `npm warn allow-scripts ...`가 뜰 때**: 무시해도 된다 - npm 11부터 생긴 보안 경고일 뿐, 기본값(`strict-allow-scripts=false`)에서는 install 스크립트(esbuild의 postinstall 등)가 그대로 실행되고 빌드에도 지장 없다(실측 확인: `npm install`이 정상 종료되고 `esbuild`/`vite` 모두 정상 동작). 경고를 없애고 싶으면 `npm approve-scripts --allow-scripts-pending`으로 승인 목록에 추가하면 된다. 같이 뜨는 `X vulnerabilities` 감사 결과, deprecated 패키지 경고도 현재로선 무시해도 되는 수준이다.

## 참고

- `scripts/setup_paths.sh`: clone 직후 1회 실행. URDF의 mesh 경로, ROS2 서버 설정 yaml의 절대경로를 이 clone 위치로 치환한다. 코드 로직은 건드리지 않으므로 재실행해도 안전(idempotent).
- `ros2_ws/README.md`: 액션/서비스 서버의 ROS2 설계 배경(청크 전송 이유, 멀티 PC 배포 시 주의사항) 기술 문서.
- `web/backend/README.md`, `web/README.md`: 웹 백엔드/프론트엔드 세부 문서.
