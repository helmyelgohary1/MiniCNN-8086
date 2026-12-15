#!/bin/bash
cd "$(dirname "$0")"

awk '
toupper($1) == "INCLUDE" {
    file = $2
    sub(/\r$/, "", file)
    while ((result = getline line < file) > 0)
        print line
    close(file)
    if (result < 0) exit 1
    next
}
{ print }
' MAIN.ASM > RUN.ASM
