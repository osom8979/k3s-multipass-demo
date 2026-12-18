#!/bin/bash
set -e

NODE_NAME="k3s-server"
TOKEN="my-k3s-secret-token"

# 1. cloud-init 설정 파일 생성
cat <<EOF > vm1-cloud-init.yaml
#cloud-config
package_update: true
packages:
  - curl

runcmd:
  - |
    curl -sfL https://get.k3s.io | K3S_TOKEN=${TOKEN} sh -s - server \
      --write-kubeconfig-mode 644 \
      --node-name ${NODE_NAME}
EOF

# 2. Multipass VM 생성 (최소 2 CPU, 2GB RAM, 10GB Disk 권장)
multipass launch --name ${NODE_NAME} \
  --cpus 2 \
  --memory 2G \
  --disk 10G \
  --cloud-init vm1-cloud-init.yaml

# 3. IP 주소 출력 (VM2 연결 시 사용)
SERVER_IP=$(multipass info ${NODE_NAME} --format csv | tail -n 1 | cut -d',' -f3)
echo "=========================================="
echo "VM1 (${NODE_NAME}) 생성 완료!"
echo "SERVER_IP: ${SERVER_IP}"
echo "다음 명령어로 VM2를 생성하세요:"
echo "./create-vm2.sh ${SERVER_IP}"
echo "=========================================="
