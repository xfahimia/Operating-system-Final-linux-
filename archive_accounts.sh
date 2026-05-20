#!/bin/bash

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root (use sudo)." 
   exit 1
fi

if [ -z "$1" ]; then
    echo "Usage: $0 <year_semester_users.csv>"
    exit 1
fi

INPUT_CSV="$1"
BASE_NAME=$(basename "$INPUT_CSV" _users.csv)
ADMIN_HOME=$(eval echo "~$SUDO_USER")
ARCHIVE_DIR="$ADMIN_HOME/archives"
ARCHIVE_FILE="$ARCHIVE_DIR/${BASE_NAME}.tar"

mkdir -p "$ARCHIVE_DIR"

declare -a VALID_DIRS
declare -a USERNAMES

while IFS=',' read -r student_id username; do
    # Skip header and blank lines
    if [[ "$student_id" == "student_id" ]]; then continue; fi
    if [[ -z "$username" ]]; then continue; fi
    
    USERNAMES+=("$username")
    if [ -d "/home/$username" ]; then
        VALID_DIRS+=("$username")
    fi
done < <(tr -d '\r' < "$INPUT_CSV")

if [ ${#VALID_DIRS[@]} -gt 0 ]; then
    echo "Creating archive at $ARCHIVE_FILE..."
    tar -cf "$ARCHIVE_FILE" -C /home "${VALID_DIRS[@]}"
    echo "Archive successfully created."
else
    echo "No valid user directories found to archive."
    exit 1
fi

for u in "${USERNAMES[@]}"; do
    if id "$u" &>/dev/null; then
        userdel -r "$u" 2>/dev/null  # The 2>/dev/null hides the harmless mail spool warnings!
        echo "Deleted user and folder: $u"
    fi
done

echo "End of semester cleanup complete."
