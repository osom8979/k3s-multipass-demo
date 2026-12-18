#!/bin/bash
set -e

SERVER_NODE="k3s-server"
NODE_NAME="k3s-worker"
TOKEN="my-k3s-secret-token"

# 1. VM1(k3s-server)의 첫 번째 IPv4 주소만 자동으로 추출
SERVER_IP=$(multipass info ${SERVER_NODE} | awk '/IPv4/ {print $2; exit}')
if [ -z "$SERVER_IP" ]; then
  echo "오류: ${SERVER_NODE}의 IP를 찾을 수 없습니다. VM1이 실행 중인지 확인하세요."
  exit 1
fi
echo "감지된 SERVER_IP: ${SERVER_IP}"

# 2. Multipass VM2 생성 (--cloud-init - 로 stdin 직접 전달하여 Snap 오류 방지)
echo "VM2(${NODE_NAME})를 생성하고 클러스터에 연결하는 중..."
multipass launch --name ${NODE_NAME} \
  --cpus 2 \
  --memory 2G \
  --disk 10G \
  --cloud-init - <<EOF
#cloud-config
package_update: true
packages:
  - curl

runcmd:
  - |
    curl -sfL https://get.k3s.io | K3S_URL=https://${SERVER_IP}:6443 K3S_TOKEN=${TOKEN} sh -s - agent \
      --node-name ${NODE_NAME}
EOF

echo "=========================================="
echo "VM2 (${NODE_NAME}) 생성 및 클러스터 연결 요청 완료!"
echo "잠시 후(약 30초~1분) 아래 명령어로 확인하세요:"
echo "multipass exec k3s-client -- kubectl get nodes -o wide"
echo "=========================================="
