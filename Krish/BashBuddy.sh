#!/bin/bash

# Colors (for fallback)
GREEN="\033[0;32m"
NC="\033[0m"

# Initialize lesson map
declare -A lessons
lessons[1]="Navigation"
lessons[2]="Files & Directories"
lessons[3]="Permissions & Processes"

PROGRESS=0

# Load lesson content
function load_lesson_content() {
    dialog --title "Lesson $1: ${lessons[$1]}" \
        --textbox "lessons/lesson$1.txt" 20 70
}

# Run command test
function ask_command() {
    local expected="$1"
    local hint="$2"
    while true; do
        exec 3>&1
        CMD=$(dialog --inputbox "Task: $hint" 10 60 2>&1 1>&3)
        exit_status=$?
        exec 3>&-
        
        if [[ $exit_status -ne 0 ]]; then
            dialog --msgbox "Cancelled." 5 30
            return 1
        fi

        if [[ "$CMD" == "$expected" ]]; then
            eval "$CMD" &>/dev/null
            dialog --msgbox "✅ Correct!" 6 40
            return 0
        else
            dialog --msgbox "❌ Incorrect! Hint: $hint" 6 60
        fi
    done
}

# Quizzes
function run_quiz() {
    local lesson=$1
    case $lesson in
        1)
            dialog --yesno "Is 'cd ..' used to go to the parent directory?" 6 50
            ;;
        2)
            dialog --yesno "Does 'rm' delete directories by default?" 6 50
            ;;
        3)
            dialog --yesno "Does 'chmod +x' add executable permission?" 6 50
            ;;
    esac
    if [[ $? -eq 0 ]]; then
        dialog --msgbox "🎉 Correct answer!" 5 40
    else
        dialog --msgbox "❌ Incorrect. Try reviewing the lesson again." 5 50
    fi
}

# Lesson logic
function run_lesson1() {
    load_lesson_content 1
    ask_command "pwd" "Print current directory"
    ask_command "ls" "List files in directory"
    ask_command "cd .." "Move one directory up"
    run_quiz 1
}
function run_lesson2() {
    load_lesson_content 2
    ask_command "mkdir testdir" "Create directory named testdir"
    ask_command "touch testfile.txt" "Create a file named testfile.txt"
    ask_command "rm testfile.txt" "Remove testfile.txt"
    run_quiz 2
}
function run_lesson3() {
    load_lesson_content 3
    ask_command "chmod +x BashBuddy.sh" "Make BashBuddy.sh executable"
    ask_command "ps aux" "List all running processes"
    ask_command "kill -9 $$" "Force kill current process"
    run_quiz 3
}

# Progress bar
function show_progress() {
    let PROGRESS+=33
    dialog --gauge "Tracking your Linux learning progress..." 10 70 <<<"$PROGRESS"
    sleep 1
}

# Menu
function main_menu() {
    while true; do
        CHOICE=$(dialog --clear --title "BashBuddy: Linux Learning" \
            --menu "Choose a lesson to begin:" 15 50 5 \
            1 "Navigation" \
            2 "Files & Directories" \
            3 "Permissions & Processes" \
            0 "Exit" \
            3>&1 1>&2 2>&3)

        case $CHOICE in
            1) run_lesson1; show_progress ;;
            2) run_lesson2; show_progress ;;
            3) run_lesson3; show_progress ;;
            0) break ;;
            *) dialog --msgbox "Invalid choice." 5 30 ;;
        esac
    done
}

# Start
dialog --title "👋 Welcome to BashBuddy" \
    --msgbox "Welcome to BashBuddy!\nAn interactive Linux shell trainer." 10 50
main_menu
clear
echo -e "${GREEN}Thank you for using BashBuddy! Happy Learning!${NC}"
