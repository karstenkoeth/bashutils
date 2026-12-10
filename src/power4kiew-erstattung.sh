#!/bin/bash

# #########################################
#
# Overview
#
# Calculates the sum of the refunds (Erstattungen) for Power für Kiew.
#
# Searches in SEARCH_FOLDER for a file 'Erstattungen_202*.md'.
# If exactly one file is found, the first table in this file is converted
# with md2csv.sh and column 4 is summed up with csv-calc-sum.sh:
#
#   cat Erstattungen_2026.md | md2csv.sh | csv-calc-sum.sh -t -f 4
#
# The sum is calculated and formatted, e.g.:
#
#   3.892,20
#
# Status and error messages are written to stderr.
# The status messages of md2csv.sh and csv-calc-sum.sh are only shown,
# if one of them fails.
#
# No file or more than one file found: Exit with error.
#
# md2csv.sh and csv-calc-sum.sh are searched in the PATH (e.g. $HOME/bin)
# and in the folder of this script.

# #########################################
#
# Versions
#
# 2026-11-28 0.01 kdk First Version from Claude with adaptions
# 2026-11-29 0.02 kdk With text replacement in input file.
# 2026-11-29 0.03 kdk With number of receipts (Anzahl Belege) replacement in input file.

PROG_NAME="Power für Kiew - Erstattung"
PROG_VERSION="0.03"
PROG_DATE="2026-11-29"
PROG_CLASS="bashutils"
PROG_SCRIPTNAME="power4kiew-erstattung.sh"

# #########################################
#
# TODOs
#

# #########################################
#
# This software is licensed under
#
# MIT license (MIT)
#
# Copyright 2026 Karsten Köth
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
# THE SOFTWARE.


# #########################################
#
# Constants
#

actDate=$(date "+%d.%m.%Y")

# Default folder with the refund files. Can be changed with -d:
DEFAULT_SEARCH_FOLDER="/Volumes/G/Documents/Personen/Ushati/"

# File name pattern of the refund files:
FILE_PATTERN="Erstattungen_202*.md"

# Text marker in the input file, which is replaced by the sum:
SUM_MARKER="PowerFourKiewSumme"
ANZ_MARKER="PowerFourKiewAnzahl"
DAY_MARKER="PowerFourKiewHeute"


# Programs used:
MD2CSV="md2csv.sh"
CSVCALCSUM="csv-calc-sum.sh"

# #########################################
#
# Variables
#

SEARCH_FOLDER="$DEFAULT_SEARCH_FOLDER"

# Found refund file:
INPUT_FILE=""

# #########################################
#
# Functions
#


# #########################################
# showHelp()
# Parameter
#    -
# Return Value
#    -
# Show help.
function showHelp()
{
    echo "[$PROG_NAME:STATUS] Program Parameter:"
    echo "    -d FOLDER : Folder with the file '$FILE_PATTERN' (default: '$DEFAULT_SEARCH_FOLDER')"
    echo "    -V        : Show Program Version"
    echo "    -h        : Show this help"
    echo "Writes the sum of column 4 of the first table in '$FILE_PATTERN' to stdout."
    echo "Copyright $PROG_DATE by Karsten Köth"
}

# #########################################
# showVersion()
# Parameter
#    -
# Return Value
#    -
# Show version information.
function showVersion()
{
    echo "$PROG_NAME ($PROG_CLASS) $PROG_VERSION"
}

# #########################################
# delFile()
# Parameter
#   1: File name
# Deletes a file, if it exists.
function delFile()
{
    if [ -f "$1" ] ; then
        rm "$1"
    fi
}

# #########################################
# echoMessage()
# Parameter
#    1: message text
# Return Value
#    -
# Write a status, warning or error message to stderr, because stdout is
# reserved for the sum.
function echoMessage()
{
    echo "$1" >&2
}

# #########################################
# findProgram()
# Parameter
#    1: program name
# Return Value
#    Full path of the program (via echo), empty if not found
# Search the program in the PATH and in the folder of this script.
function findProgram()
{
    local program="$1"
    local scriptFolder

    if command -v "$program" > /dev/null 2>&1 ; then
        command -v "$program"
        return
    fi

    scriptFolder=$(cd "$(dirname "$0")" && pwd)
    if [ -x "$scriptFolder/$program" ] ; then
        echo "$scriptFolder/$program"
    fi
}

# #########################################
# findInputFile()
# Parameter
#    -
# Return Value
#    -
# Search exactly one file FILE_PATTERN in SEARCH_FOLDER and store it in INPUT_FILE.
function findInputFile()
{
    local files=()
    local file

    if [ ! -d "$SEARCH_FOLDER" ] ; then
        echoMessage "[$PROG_NAME:ERROR] Folder '$SEARCH_FOLDER' not found. Exit." ; exit 1
    fi

    # Only regular files, also with blanks in the folder name:
    for file in "${SEARCH_FOLDER%/}"/$FILE_PATTERN ; do
        if [ -f "$file" ] ; then
            files+=("$file")
        fi
    done

    if [ "${#files[@]}" -eq 0 ] ; then
        echoMessage "[$PROG_NAME:ERROR] No file '$FILE_PATTERN' found in '$SEARCH_FOLDER'. Exit." ; exit 1
    fi

    if [ "${#files[@]}" -gt 1 ] ; then
        echoMessage "[$PROG_NAME:ERROR] ${#files[@]} files '$FILE_PATTERN' found in '$SEARCH_FOLDER', only one is allowed:"
        for file in "${files[@]}" ; do
            echoMessage "    $file"
        done
        echoMessage "[$PROG_NAME:ERROR] Exit." ; exit 1
    fi

    INPUT_FILE="${files[0]}"
}

# #########################################
#
# Main
#

# Check for program parameters:
while [ $# -gt 0 ] ; do
    case "$1" in
        -V)
            showVersion ; exit 0
            ;;
        -h)
            showHelp ; exit 0
            ;;
        -d)
            if [ $# -lt 2 ] ; then
                echoMessage "[$PROG_NAME:ERROR] Missing folder for -d. Use -h for help. Exit." ; exit 1
            fi
            SEARCH_FOLDER="$2"
            shift 2
            ;;
        *)
            echoMessage "[$PROG_NAME:ERROR] Unknown parameter '$1'. Use -h for help. Exit." ; exit 1
            ;;
    esac
done

md2csvPath=$(findProgram "$MD2CSV")
if [ -z "$md2csvPath" ] ; then
    echoMessage "[$PROG_NAME:ERROR] Program '$MD2CSV' not found. Exit." ; exit 1
fi
csvCalcSumPath=$(findProgram "$CSVCALCSUM")
if [ -z "$csvCalcSumPath" ] ; then
    echoMessage "[$PROG_NAME:ERROR] Program '$CSVCALCSUM' not found. Exit." ; exit 1
fi

findInputFile

# The messages of md2csv.sh and csv-calc-sum.sh are collected in a temporary
# file and only shown in case of an error:
errorFile=$(mktemp)
trap 'rm -f "$errorFile"' EXIT

# 'pipefail': The pipe fails, if one of the programs fails:
result=$(set -o pipefail ; cat "$INPUT_FILE" | "$md2csvPath" 2>> "$errorFile" | "$csvCalcSumPath" -t -f 4 2>> "$errorFile")
status=$?

if [ "$status" -ne 0 ] || [ -z "$result" ] ; then
    cat "$errorFile" >&2
    echoMessage "[$PROG_NAME:ERROR] Sum of '$INPUT_FILE' couldn't be calculated. Exit." ; 
    delFile "$errorFile"
    exit 1
fi

# echo "$result"

AnzBelege=$(set -o pipefail ; cat "$INPUT_FILE" | "$md2csvPath" 2>> "$errorFile" | wc -l 2>> "$errorFile")
status=$?

if [ "$status" -ne 0 ] || [ -z "$AnzBelege" ] ; then
    cat "$errorFile" >&2
    echoMessage "[$PROG_NAME:ERROR] Number of record lines in '$INPUT_FILE' couldn't be counted. Exit." ; 
    delFile "$errorFile"
    exit 1
fi

# Number of receipts without header line and total line:
AnzBelege=$(echo "$AnzBelege" | tr -d '[:space:]')
if [[ "$AnzBelege" =~ ^[0-9]+$ ]] && [ "$AnzBelege" -ge 2 ] ; then
    AnzBelege=$((AnzBelege - 2))
fi

# Replace the text marker in the input file with the sum:
countMarker=$(grep -o "$SUM_MARKER" "$INPUT_FILE" | wc -l | tr -d ' ')
if [ "$countMarker" -gt 0 ] ; then
    tmpFile=$(mktemp)
    if sed "s/$SUM_MARKER/$result/g" "$INPUT_FILE" > "$tmpFile" && cat "$tmpFile" > "$INPUT_FILE" ; then
        echo "[$PROG_NAME:STATUS] $countMarker x '$SUM_MARKER' replaced by '$result' in '$INPUT_FILE'."
    else
        echoMessage "[$PROG_NAME:ERROR] Can't replace '$SUM_MARKER' by '$result' in '$INPUT_FILE'."
        delFile "$tmpFile"
        exit 1
    fi
    delFile "$tmpFile"
else
    echoMessage "[$PROG_NAME:WARNING] No '$SUM_MARKER' found in '$INPUT_FILE'."
fi

countMarker=$(grep -o "$ANZ_MARKER" "$INPUT_FILE" | wc -l | tr -d ' ')
if [ "$countMarker" -gt 0 ] ; then
    tmpFile=$(mktemp)
    if sed "s/$ANZ_MARKER/$AnzBelege/g" "$INPUT_FILE" > "$tmpFile" && cat "$tmpFile" > "$INPUT_FILE" ; then
        echo "[$PROG_NAME:STATUS] $countMarker x '$ANZ_MARKER' replaced by '$AnzBelege' in '$INPUT_FILE'."
    else
        echoMessage "[$PROG_NAME:ERROR] Can't replace '$ANZ_MARKER' by '$AnzBelege' in '$INPUT_FILE'."
        delFile "$tmpFile"
        exit 1
    fi
    delFile "$tmpFile"
else
    echoMessage "[$PROG_NAME:WARNING] No '$ANZ_MARKER' found in '$INPUT_FILE'."
fi

countMarker=$(grep -o "$DAY_MARKER" "$INPUT_FILE" | wc -l | tr -d ' ')
if [ "$countMarker" -gt 0 ] ; then
    tmpFile=$(mktemp)
    if sed "s/$DAY_MARKER/$actDate/g" "$INPUT_FILE" > "$tmpFile" && cat "$tmpFile" > "$INPUT_FILE" ; then
        echo "[$PROG_NAME:STATUS] $countMarker x '$DAY_MARKER' replaced by '$actDate' in '$INPUT_FILE'."
    else
        echoMessage "[$PROG_NAME:ERROR] Can't replace '$DAY_MARKER' by '$actDate' in '$INPUT_FILE'."
        delFile "$tmpFile"
        exit 1
    fi
    delFile "$tmpFile"
else
    echoMessage "[$PROG_NAME:WARNING] No '$DAY_MARKER' found in '$INPUT_FILE'."
fi
