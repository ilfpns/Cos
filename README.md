# Cos

ROS2 × CUDA 학습용 워크스페이스. 맥의 UTM VM에서 연습하고, 실제 실행은 Jetson Orin Nano에서 한다.

## 환경

| 항목 | 값 |
|---|---|
| 호스트 | MacBook (Apple Silicon) + UTM 5 (QEMU 가상화) |
| OS | Ubuntu 22.04.5 LTS arm64 (Server + ubuntu-desktop) |
| VM 사양 | RAM 8GB, CPU 4코어, 디스크 64GB (LVM 없음) |
| ROS2 | Humble (`ros-humble-desktop`, `ros-dev-tools`) |
| 타깃 보드 | Jetson Orin Nano (JetPack 6, Ubuntu 22.04) |

## VM 세팅 요약

1. `brew install --cask utm`
2. Ubuntu 22.04.5 live server arm64 ISO 다운로드 후 SHA256 확인
3. UTM: 가상화 → Linux, Apple 가상화 끔(QEMU), RAM 8GB / 4코어 / 64GB, OpenGL 가속 끔
4. 설치: Ubuntu Server, LVM 끔, OpenSSH server 설치
5. 설치 후 ISO 제거, `apt upgrade`, `ubuntu-desktop` 설치
6. ROS2 apt 소스: `ros2-apt-source` 패키지(1.3.0) 설치 → `ros-humble-desktop ros-dev-tools`
7. `~/.bashrc`에 `source /opt/ros/humble/setup.bash`
8. 맥에서 SSH 키 등록, `~/.ssh/config` 별칭으로 `ssh cos` 접속

네트워크는 UTM 공유(NAT). Jetson과 DDS로 통신할 때 브리지(en0)로 바꾼다.

## 빌드

```bash
cd ~/ros2_ws
colcon build
source install/setup.bash
```

`build/`, `install/`, `log/`는 커밋하지 않는다.
