#!/bin/bash

cd "$(dirname "$0")"

dosbox \
    -c "mount c \"$PWD\"" \
    -c "c:" \
    -c "RUN.EXE"
