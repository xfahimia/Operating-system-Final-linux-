#!/bin/bash

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root (use sudo)." 
   exit 1
fi

if [ -z "$1" ]; then
    echo "Usage: $0 <year_semester.csv>"
    exit 1
fi

INPUT_CSV="$1"
BASE_NAME=$(basename "$INPUT_CSV" .csv)
OUTPUT_CSV="${BASE_NAME}_users.csv"
DEFAULT_PASSWORD="ChangeMe123!"

echo "student_id,username" > "$OUTPUT_CSV"

tr -d '\r' < "$INPUT_CSV" | while IFS=',' read -r student_id last_name first_name; do
    # Skip the header row
    if [[ "$student_id" == "student_id" ]]; then continue; fi
    
    # FIXED: Skip completely blank lines
    if [[ -z "$student_id" ]]; then continue; fi

    f_init=$(echo "${first_name:0:1}" | tr '[:upper:]' '[:lower:]')
    l_name=$(echo "$last_name" | tr '[:upper:]' '[:lower:]' | tr -d ' ')
    username="${f_init}${l_name}${student_id}"

    if id "$username" &>/dev/null; then
        echo "User $username already exists, skipping."
        continue
    fi

    useradd -m -g students -s /bin/bash "$username"
    echo "$username:$DEFAULT_PASSWORD" | chpasswd
    chage -d 0 "$username"

    USER_HOME="/home/$username"
    mkdir -p "$USER_HOME/documents" "$USER_HOME/code"
    
    cat <<EOF > "$USER_HOME/POLICY.md"
# System Use Policy
1. No unauthorized sharing of access credentials.
2. Server resources are for academic purposes only.
3. Violation of these rules will result in account suspension.
EOF

    chown -R "$username:students" "$USER_HOME"
    chmod 700 "$USER_HOME"

    echo "$student_id,$username" >> "$OUTPUT_CSV"
    echo "Created user: $username"
done

echo "Account creation complete. Credentials mapped in $OUTPUT_CSV."

