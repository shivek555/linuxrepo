#!/bin/bash
sud
LOG_FILE="/var/log/network_utility.log"
BLOCKED_LIST="/etc/network_utility/blocked_list.txt"

# Ensure necessary directories and files exist
function setup_environment() {
    sudo mkdir -p /etc/network_utility
    sudo touch "$BLOCKED_LIST"
    sudo chmod 666 "$BLOCKED_LIST"
    sudo touch "$LOG_FILE"
    sudo chmod 666 "$LOG_FILE"
}

# Ensure iptables-persistent is installed
function ensure_persistence() {
    if ! dpkg -s iptables-persistent &>/dev/null; then
        echo "Installing iptables-persistent..."
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y iptables-persistent
    fi
}

# Save iptables rules persistently
function save_iptables() {
    sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
    log_action "iptables rules saved persistently"
}

# Logging
function log_action() {
    echo "$(date): $1" | sudo tee -a "$LOG_FILE" > /dev/null
}

# Monitoring functions
function monitor_menu() {
    dialog --title "Monitor Options" --menu "Choose a monitoring method:" 15 50 4 \
        1 "Monitor by Port" \
        2 "Monitor by Application" \
        3 "Back to Main Menu" 2> choice.txt
    choice=$(<choice.txt)
    case $choice in
        1) monitor_by_port ;;
        2) monitor_by_app ;;
    esac
}

# Check if port or app is in blocked list
function is_blocked() {
    entry="$1"
    grep -qi "$entry" "$BLOCKED_LIST"
}

# Monitor by Port (Real-time)
function monitor_by_port() {
    port=$(dialog --inputbox "Enter port number to monitor:" 8 40 3>&1 1>&2 2>&3 3>&-)
    
    if [[ -z "$port" ]]; then
        return
    fi

    # Check if the port is blocked
    if is_blocked "PORT:$port"; then
        dialog --msgbox "Port $port is blocked and cannot be monitored." 6 50
        return
    fi

    while true; do
        result=$(sudo lsof -i :$port)
        if [[ -z "$result" ]]; then
            result="No active connections found for port $port."
        fi
        dialog --title "Monitoring Port $port" --yes-label "Refresh" --no-label "Back" --yesno "$result" 20 100
        response=$?
        if [[ $response -eq 1 ]]; then
            break
        fi
    done
}

# Monitor by Application (Real-time)
function monitor_by_app() {
    app=$(dialog --inputbox "Enter application name:" 8 40 3>&1 1>&2 2>&3 3>&-)

    if [[ -z "$app" ]]; then
        return
    fi

    # Check if the app is blocked
    if is_blocked "APP:$app"; then
        dialog --msgbox "$app is blocked and cannot be monitored." 6 50
        return
    fi

    while true; do
        result=$(sudo lsof -i -nP | grep -i "$app")
        if [[ -z "$result" ]]; then
            result="No active network usage detected for application $app."
        fi
        dialog --title "Monitoring App $app" --yes-label "Refresh" --no-label "Back" --yesno "$result" 20 100
        response=$?
        if [[ $response -eq 1 ]]; then
            break
        fi
    done
}

# Blocking functions
function block_menu() {
    dialog --title "Block Options" --menu "Choose block method:" 15 50 5 \
        1 "Block Port" \
        2 "Block Application (by port)" \
        3 "Unblock from Block List" \
        4 "Back to Main Menu" 2> choice.txt
    choice=$(<choice.txt)
    case $choice in
        1) block_port ;;
        2) block_app ;;
        3) unblock_from_list ;;
    esac
}

# Block Port
function block_port() {
    port=$(dialog --inputbox "Enter port to block:" 8 40 3>&1 1>&2 2>&3 3>&-)
    
    if [[ -z "$port" ]]; then
        return
    fi

    sudo iptables -A OUTPUT -p tcp --dport "$port" -j REJECT
    echo "PORT:$port" | sudo tee -a "$BLOCKED_LIST" > /dev/null
    save_iptables
    log_action "Blocked port $port"
    dialog --msgbox "Port $port blocked!" 6 40
}

# Block Application
function block_app() {
    app=$(dialog --inputbox "Enter app name (to find its port):" 8 40 3>&1 1>&2 2>&3 3>&-)

    if [[ -z "$app" ]]; then
        return
    fi

    port=$(sudo lsof -i -nP | grep -i "$app" | awk '{print $9}' | cut -d':' -f2 | head -n 1)
    if [[ -z "$port" ]]; then
        dialog --msgbox "Could not detect port for $app!" 6 50
    else
        sudo iptables -A OUTPUT -p tcp --dport "$port" -j REJECT
        echo "APP:$app:$port" | sudo tee -a "$BLOCKED_LIST" > /dev/null
        save_iptables
        log_action "Blocked app $app on port $port"
        dialog --msgbox "Blocked $app on port $port!" 6 50
    fi
}

# Unblock from list
function unblock_from_list() {
    mapfile -t entries < "$BLOCKED_LIST"
    if [[ ${#entries[@]} -eq 0 ]]; then
        dialog --msgbox "No blocked entries found." 6 40
        return
    fi

    # Create dialog list format
    list=()
    index=0
    for entry in "${entries[@]}"; do
        list+=($index "$entry")
        ((index++))
    done

    dialog --menu "Select entry to unblock:" 20 60 10 "${list[@]}" 2> choice.txt
    selected_index=$(<choice.txt)

    if [[ -z "$selected_index" ]]; then
        return
    fi

    selected_entry="${entries[$selected_index]}"

    if [[ $selected_entry == PORT:* ]]; then
        port=$(echo "$selected_entry" | cut -d':' -f2)
        sudo iptables -D OUTPUT -p tcp --dport "$port" -j REJECT
        log_action "Unblocked port $port"
    elif [[ $selected_entry == APP:* ]]; then
        app=$(echo "$selected_entry" | cut -d':' -f2)
        port=$(echo "$selected_entry" | cut -d':' -f3)
        sudo iptables -D OUTPUT -p tcp --dport "$port" -j REJECT
        log_action "Unblocked app $app on port $port"
    fi

    # Remove entry correctly
    sudo sed -i "$((selected_index+1))d" "$BLOCKED_LIST"
    save_iptables
    dialog --msgbox "Unblocked successfully!" 6 40
}

# Main Menu
function main_menu() {
    dialog --title "Network Block & Monitor Utility" --menu "Choose an option:" 15 50 6 \
        1 "Block & Unblock Network" \
        2 "Monitor Network Activity" \
        3 "Exit" 2> choice.txt

    choice=$(<choice.txt)
    case $choice in
        1) block_menu ;;
        2) monitor_menu ;;
        3) exit 0 ;;
    esac
}

# Initialize
setup_environment
ensure_persistence

# Main program loop
while true; do
    main_menu
done
