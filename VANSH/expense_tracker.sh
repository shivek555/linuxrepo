#!/bin/bash

USERS_FILE="users.txt"
CURRENT_USER=""

# Ensure users file exists
touch "$USERS_FILE"

function login_menu() {
    while true; do
        CHOICE=$(dialog --clear --backtitle "Finance Tracker" --title "Welcome" \
            --menu "Choose an option:" 15 50 4 \
            1 "Login" \
            2 "Signup" \
            3 "Exit" \
            3>&1 1>&2 2>&3)

        case $CHOICE in
            1) login ;;
            2) signup ;;
            3) clear; exit ;;
        esac
    done
}

function login() {
    USERNAME=$(dialog --inputbox "Enter Username:" 8 40 3>&1 1>&2 2>&3)
    PASSWORD=$(dialog --passwordbox "Enter Password:" 8 40 3>&1 1>&2 2>&3)

    if grep -q "^$USERNAME:$PASSWORD$" "$USERS_FILE"; then
        CURRENT_USER="$USERNAME"
        main_menu
    else
        dialog --msgbox "Invalid credentials!" 6 40
    fi
}

function signup() {
    USERNAME=$(dialog --inputbox "Choose Username:" 8 40 3>&1 1>&2 2>&3)
    PASSWORD=$(dialog --passwordbox "Choose Password:" 8 40 3>&1 1>&2 2>&3)

    if grep -q "^$USERNAME:" "$USERS_FILE"; then
        dialog --msgbox "Username already exists!" 6 40
    else
        echo "$USERNAME:$PASSWORD" >> "$USERS_FILE"
        dialog --msgbox "Signup successful!" 6 40
    fi
}

function main_menu() {
    while true; do
        CHOICE=$(dialog --clear --backtitle "Finance Tracker" --title "Hello, $CURRENT_USER" \
            --menu "Choose an action:" 18 60 7 \
            1 "Add Expense" \
            2 "Add Income" \
            3 "View Expenses" \
            4 "View Income" \
            5 "View Summary" \
            6 "Logout" \
            3>&1 1>&2 2>&3)

        case $CHOICE in
            1) add_expense ;;
            2) add_income ;;
            3) view_file "expenses_$CURRENT_USER.txt" "Expenses" ;;
            4) view_file "income_$CURRENT_USER.txt" "Income" ;;
            5) show_summary ;;
            6) CURRENT_USER=""; login_menu ;;
        esac
    done
}

function add_expense() {
    DATE=$(dialog --inputbox "Enter date (YYYY-MM-DD):" 8 40 3>&1 1>&2 2>&3)
    AMOUNT=$(dialog --inputbox "Enter amount:" 8 40 3>&1 1>&2 2>&3)
    NOTE=$(dialog --inputbox "Enter note/description:" 8 40 3>&1 1>&2 2>&3)

    echo "$DATE | $AMOUNT | $NOTE" >> "expenses_$CURRENT_USER.txt"
    dialog --msgbox "Expense added successfully!" 6 40
}

function add_income() {
    DATE=$(dialog --inputbox "Enter date (YYYY-MM-DD):" 8 40 3>&1 1>&2 2>&3)
    AMOUNT=$(dialog --inputbox "Enter amount:" 8 40 3>&1 1>&2 2>&3)
    SOURCE=$(dialog --inputbox "Enter source/description:" 8 40 3>&1 1>&2 2>&3)

    echo "$DATE | $AMOUNT | $SOURCE" >> "income_$CURRENT_USER.txt"
    dialog --msgbox "Income added successfully!" 6 40
}

function view_file() {
    FILE="$1"
    TITLE="$2"
    if [[ -f "$FILE" ]]; then
        dialog --title "$TITLE" --textbox "$FILE" 20 60
    else
        dialog --msgbox "No $TITLE records found." 6 40
    fi
}

function show_summary() {
    EXPENSE_TOTAL=$(awk -F'|' '{sum += $2} END {print sum}' "expenses_$CURRENT_USER.txt" 2>/dev/null)
    INCOME_TOTAL=$(awk -F'|' '{sum += $2} END {print sum}' "income_$CURRENT_USER.txt" 2>/dev/null)

    # Set defaults if empty
    [[ -z "$EXPENSE_TOTAL" ]] && EXPENSE_TOTAL=0
    [[ -z "$INCOME_TOTAL" ]] && INCOME_TOTAL=0

    BALANCE=$(echo "$INCOME_TOTAL - $EXPENSE_TOTAL" | bc)

    dialog --msgbox "💰 Summary for $CURRENT_USER\n\nTotal Income: ₹$INCOME_TOTAL\nTotal Expenses: ₹$EXPENSE_TOTAL\n-------------------------\nCurrent Balance: ₹$BALANCE" 12 50
}

# Run the app
login_menu
