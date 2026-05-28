#!/bin/bash
# ==============================================================================
# External Node: Proxy Backend & Advanced User Management System
# ==============================================================================

# Ensure script is run as root
if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root. Please use sudo." 
   exit 1
fi

DB_FILE="/opt/proxy_users.db"
CONFIG_FILE="/usr/local/etc/xray/config.json"

# Function: Install Prerequisites
install_prerequisites() {
    echo "[+] Installing essential packages (jq, uuid-runtime, curl)..."
    apt-get update -y > /dev/null 2>&1
    apt-get install -y jq uuid-runtime curl cron > /dev/null 2>&1
    
    if [ ! -f "$DB_FILE" ]; then
        touch "$DB_FILE"
        echo "[+] Initialized user database."
    fi
    echo "[+] Prerequisites installed successfully."
}

# Function: Add a New User
add_user() {
    read -p "Enter a unique username: " username
    
    # Check if user exists
    if grep -q "^$username:" "$DB_FILE" 2>/dev/null; then
        echo "[-] Error: Username '$username' already exists!"
        return
    fi

    read -p "Enter validity period in days (e.g., 30): " days
    
    client_uuid=$(uuidgen)
    current_epoch=$(date +%s)
    expiry_epoch=$((current_epoch + (days * 86400)))
    expiry_date=$(date -d @$expiry_epoch +"%Y-%m-%d %H:%M:%S")

    # Save to Database (Format: username:uuid:expiry_epoch)
    echo "$username:$client_uuid:$expiry_epoch" >> "$DB_FILE"
    
    echo "======================================================"
    echo "[+] User created successfully!"
    echo "    Username: $username"
    echo "    UUID:     $client_uuid"
    echo "    Expires:  $expiry_date"
    echo "======================================================"
    
    # Note: In a full production script, you would use 'jq' here 
    # to inject the $client_uuid into your $CONFIG_FILE and restart the service.
    # e.g., jq '.inbounds[0].settings.clients += [{"id": "'$client_uuid'", "email": "'$username'"}]' config.json > tmp.json && mv tmp.json config.json
}

# Function: Remove a User
remove_user() {
    read -p "Enter the username to remove: " username
    
    if grep -q "^$username:" "$DB_FILE"; then
        sed -i "/^$username:/d" "$DB_FILE"
        echo "[+] User '$username' has been successfully removed from the database."
        
        # Note: You would also use 'jq' to remove the user from $CONFIG_FILE here.
    else
        echo "[-] Error: Username '$username' not found."
    fi
}

# Function: Display Active Users
list_users() {
    echo "==================== ACTIVE USERS ===================="
    current_epoch=$(date +%s)
    
    if [ ! -s "$DB_FILE" ]; then
        echo "No users found."
    else
        while IFS=: read -r uname uuuid uexp; do
            if [ "$current_epoch" -gt "$uexp" ]; then
                status="EXPIRED"
            else
                status="ACTIVE"
            fi
            human_date=$(date -d @$uexp +"%Y-%m-%d")
            printf "User: %-15s | Status: %-8s | Expiry: %s\n" "$uname" "$status" "$human_date"
        done < "$DB_FILE"
    fi
    echo "======================================================"
}

# Main Menu Loop
while true; do
    echo ""
    echo "==== EXTERNAL NODE MANAGEMENT PANEL ===="
    echo "1. Install/Verify Prerequisites"
    echo "2. Create New User (with Expiry)"
    echo "3. Remove User"
    echo "4. List All Users"
    echo "5. Exit"
    read -p "Select an option [1-5]: " choice
    
    case $choice in
        1) install_prerequisites ;;
        2) add_user ;;
        3) remove_user ;;
        4) list_users ;;
        5) echo "Exiting..."; exit 0 ;;
        *) echo "Invalid option, please try again." ;;
    esac
done
