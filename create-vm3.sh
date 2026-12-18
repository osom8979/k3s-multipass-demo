#!/bin/bash
set -e

SERVER_NODE="k3s-server"
CLIENT_NODE="k3s-client"
KUBECONFIG_LOCAL="./k3s.yaml"
HELLO_YAML="./hello-all.yaml"

# 1. VM1(k3s-server)의 첫 번째 IPv4 주소만 정확히 추출
SERVER_IP=$(multipass info ${SERVER_NODE} | awk '/IPv4/ {print $2; exit}')
if [ -z "$SERVER_IP" ]; then
  echo "오류: ${SERVER_NODE}의 IP를 찾을 수 없습니다. VM1이 실행 중인지 확인하세요."
  exit 1
fi
echo "감지된 SERVER_IP: ${SERVER_IP}"

# 2. VM1에서 kubeconfig 복사 및 IP 치환
echo "VM1(${SERVER_IP})에서 kubeconfig를 가져오는 중..."
multipass exec ${SERVER_NODE} -- cat /etc/rancher/k3s/k3s.yaml > ${KUBECONFIG_LOCAL}
sed -i "s|127.0.0.1|${SERVER_IP}|g" ${KUBECONFIG_LOCAL}

# 3. 세 번째 Multipass VM 생성 (--cloud-init - 로 stdin 직접 전달하여 Snap 오류 방지)
#    cloud-init 내에서 .kube 디렉터리 소유권을 ubuntu로 미리 지정하여 SFTP 권한 오류 방지
echo "VM3(${CLIENT_NODE})를 생성하는 중..."
multipass launch --name ${CLIENT_NODE} \
  --cpus 1 \
  --memory 1G \
  --disk 5G \
  --cloud-init - <<EOF
#cloud-config
package_update: true
packages:
  - curl

runcmd:
  - |
    curl -LO "https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm -f kubectl
    mkdir -p /home/ubuntu/.kube
    chown -R ubuntu:ubuntu /home/ubuntu/.kube
EOF

# 4. 디렉터리 소유권 보장 후 치환된 kubeconfig 전송 및 권한 설정
echo "VM3(${CLIENT_NODE})에 kubeconfig를 주입하는 중..."
multipass exec ${CLIENT_NODE} -- sudo mkdir -p /home/ubuntu/.kube
multipass exec ${CLIENT_NODE} -- sudo chown -R ubuntu:ubuntu /home/ubuntu/.kube
multipass transfer ${KUBECONFIG_LOCAL} ${CLIENT_NODE}:/home/ubuntu/.kube/config
multipass transfer ${HELLO_YAML} ${CLIENT_NODE}:/home/ubuntu/
multipass exec ${CLIENT_NODE} -- chmod 600 /home/ubuntu/.kube/config

echo "=========================================="
echo "VM3 (${CLIENT_NODE}) 생성 및 kubectl 설정 완료!"
echo "확인 명령어: multipass exec ${CLIENT_NODE} -- kubectl get nodes -o wide"
echo "=========================================="
