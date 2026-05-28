#!/bin/bash
# ==============================================================================
# Internal Node: Secure Relay & Anti-Filtering Tunnel
# ==============================================================================

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root. Please use sudo." 
   exit 1
fi

# Function: Install Prerequisites
setup_tunnel_core() {
    echo "[+] Installing necessary packages for secure tunneling..."
    apt-get update -y > /dev/null 2>&1
    
    # Installing GOST (A highly secure relay tool)
    if ! command -v gost &> /dev/null; then
        echo "[+] Downloading and installing GOST relay core..."
        wget -qO gost.gz https://github.com/ginuerzh/gost/releases/download/v2.11.5/gost-linux-amd64-2.11.5.gz
        gzip -d gost.gz
        mv gost /usr/local/bin/gost
        chmod +x /usr/local/bin/gost
    fi
    echo "[+] Tunnel core is ready."
}

# Function: Configure and Start Tunnel
configure_tunnel() {
    read -p "Enter the EXTERNAL Server IP: " ext_ip
    read -p "Enter the EXTERNAL Server Port (e.g., 443): " ext_port
    read -p "Enter the local LISTENING Port for Iran users (e.g., 8443): " local_port
    
    # Creating a systemd service for persistence and background execution
    cat <<EOF > /etc/systemd/system/secure-relay.service
[Unit]
Description=Secure Relay to External Server
After=network.target

[Service]
Type=simple
# Forwarding traffic securely via TLS to bypass deep packet inspection
ExecStart=/usr/local/bin/gost -L=tcp://:$local_port -F=relay+tls://$ext_ip:$ext_port
Restart=on-failure
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable secure-relay.service > /dev/null 2>&1
    systemctl restart secure-relay.service
    
    echo "======================================================"
    echo "[+] Tunnel connection successfully established!"
    echo "    Local Port (Iran): $local_port"
    echo "    Forwarding to:     $ext_ip:$ext_port (Encrypted)"
    echo "    Status:            Active & Running in background"
    echo "======================================================"
}

# Function: Stop Tunnel
stop_tunnel() {
    systemctl stop secure-relay.service > /dev/null 2>&1
    systemctl disable secure-relay.service > /dev/null 2>&1
    rm -f /etc/systemd/system/secure-relay.service
    systemctl daemon-reload
    echo "[+] Tunnel service stopped and removed."
}

# Main Menu Loop
while true; do
    echo ""
    echo "==== INTERNAL RELAY MANAGEMENT PANEL ===="
    echo "1. Install Tunneling Prerequisites"
    echo "2. Setup & Start Secure Tunnel"
    echo "3. Stop Secure Tunnel"
    echo "4. Check Tunnel Status"
    echo "5. Exit"
    read -p "Select an option [1-5]: " choice
    
    case $choice in
        1) setup_tunnel_core ;;
        2) configure_tunnel ;;
        3) stop_tunnel ;;
        4) systemctl status secure-relay.service --no-pager | grep Active ;;
        5) echo "Exiting..."; exit 0 ;;
        *) echo "Invalid option, please try again." ;;
    esac
done
