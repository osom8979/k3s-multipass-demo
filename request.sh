#!/bin/bash
set -e

SERVER_NODE=k3s-server
SERVER_IP=$(multipass info ${SERVER_NODE} | awk '/IPv4/ {print $2; exit}')

curl -H "Host: hello.example.com" "http://$SERVER_IP/"
