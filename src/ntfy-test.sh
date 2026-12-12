#!/bin/bash

# #########################################
#
# Overview
#
# Sends a message to a ntfy.sh topic.
# The topic is defined in the configuration file ~/.ntfy.ini, for example:
#     topic = my-secret-topic
#
# Usage:
#     ntfy-test.sh "Hello World"
#     ntfy-test.sh -V
#     ntfy-test.sh -h
#
# Script messages go to stderr; the response from ntfy.sh goes to stdout.

# #########################################
#
# Versions
#
# 2026-12-11 0.01 kdk First Version from Claude with adaptions from Karsten.
# 2026-12-12 0.02 kdk Added -m

PROG_NAME="ntfy Test"
PROG_VERSION="0.02"
PROG_DATE="2026-12-12"
PROG_CLASS="bashutils"
PROG_SCRIPTNAME="ntfy-test.sh"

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

IniFile="$HOME/.ntfy.ini"
NtfyServer="ntfy.sh"

# #########################################
#
# Variables
#

Topic=""
MARKDOWN=""
ntfyoption=""

# #########################################
#
# Functions
#

# #########################################
# echoMessage()
# Parameter
#    1: Status (STATUS, WARNING, ERROR)
#    2: Text
# Return Value
#    -
# Outputs a message to stderr.
function echoMessage()
{
    echo "[$PROG_NAME:$1] $2" >&2
}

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
    echo "    Text   : Text which will be sent to the topic specified in $IniFile"
    echo "    -V     : Show Program Version"
    echo "    -h     : Show this help"
    echo "    -m     : Use Markdown formatting"
    echo "[$PROG_NAME:STATUS] Content of $IniFile, Example:"
    echo "    topic = my-secret-topic"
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
# readTopic()
# Parameter
#    -
# Return Value
#    0: Thema gefunden, steht in $Topic
#    1: Fehler
# Liest das Thema aus der ini-Datei.
function readTopic()
{
    if [ ! -f "$IniFile" ] ; then
        echoMessage "ERROR" "Config file $IniFile is missing."
        return 1
    fi
    Topic=$(grep -i "^[[:space:]]*topic[[:space:]]*=" "$IniFile" | tail -n 1 | cut -d "=" -f 2 | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    if [ -z "$Topic" ] ; then
        echoMessage "ERROR" "No entry 'topic = ...' found in $IniFile."
        return 1
    fi
    return 0
}

# #########################################
#
# Main
#

# Check for program parameters:
if [ $# -lt 1 ] || [ $# -gt 2 ] ; then
    echoMessage "ERROR" "Program needs one or two parameters (Text, -h or -V). Exit."
    exit 1
fi

if [ "$1" = "-V" ] ; then
    showVersion ; exit 0
elif [ "$1" = "-h" ] ; then
    showHelp ; exit 0
elif [ "$1" = "-m" ] ; then
    MARKDOWN="true"
    shift
fi

if [ -z "$1" ] ; then
    echoMessage "ERROR" "Empty message. Exit."
    exit 1
fi

if ! command -v curl > /dev/null 2>&1 ; then
    echoMessage "ERROR" "curl is not installed. Exit."
    exit 1
fi

readTopic || exit 1

# Markdown is not interpreted on iOS App.
if [ "$MARKDOWN" = "true" ] ; then
    ntfyoption="Markdown: yes"
fi

# Supports Title:
# -H "X-Title: Super Titel"

# Supports Emoticons:
# -H "X-Tags: smiley"
# -H "X-Tags: sunny"
# -H "X-Tags: green_book"
# -H "X-Tags: zap"
# See: https://docs.ntfy.sh/publish/#tags-emojis
curl -s -f -d "Test von **Bold**" -H "X-Tags: zap" -H "X-Title: $PROG_NAME" -H "Markdown: yes" "$NtfyServer/$Topic"

echoMessage "STATUS" "Sending '$1' to $NtfyServer/$Topic ..."
# -s: Silent mode. Don't show progress meter or error messages. Makes Curl mute.
# -f: Fail silently (no output at all) on HTTP errors (but will still exit with a non-zero status).
if curl -s -f -d "$1" -H "$ntfyoption" "$NtfyServer/$Topic" ; then
    #echo ""
    #echoMessage "STATUS" "Done."
    exit 0
else
    echoMessage "ERROR" "Failed to send message." # to $NtfyServer/$Topic."
    exit 1
fi

