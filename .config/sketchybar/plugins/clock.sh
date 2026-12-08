#!/bin/bash
# Runs once a minute, on the minute: the label only shows minutes, so each run sets
# update_freq to the seconds left until the next one (sketchybar resets its counter
# on every run). Also runs on system_woke so it's right straight after sleep.
IFS='|' read -r sec label <<< "$(date '+%S|%a %-d %b  %H:%M')"
sketchybar --set "$NAME" label="$label" update_freq=$((60 - 10#$sec))
