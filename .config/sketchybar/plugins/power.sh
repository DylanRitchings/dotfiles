#!/bin/bash
# Mac-style battery: "58% <glyph>". Percent goes in icon, SF Symbol in label,
# so the percent sits left of the glyph like the native menu bar.

# Clicking the battery opens coconutBattery; quit it once focus moves elsewhere.
if [ "$SENDER" = "front_app_switched" ]; then
  [ "$INFO" != "coconutBattery" ] && pkill -x coconutBattery
  exit 0
fi

BATT=$(pmset -g batt)
PERCENT=$(echo "$BATT" | grep -Eo "\d+%" | cut -d% -f1)

case ${PERCENT} in
  9[0-9]|100) GLYPH="􀛨" ;;
  [6-8][0-9]) GLYPH="􀺸" ;;
  [3-5][0-9]) GLYPH="􀺶" ;;
  [1-2][0-9]) GLYPH="􀛩" ;;
  *) GLYPH="􀛪" ;;
esac

source ~/.config/sketchybar/theme.sh
COLOR=$TEXT
[[ $BATT == *"AC Power"* ]] && GLYPH="􀢋"
# "; charging;" only while actually charging, not "charged" or "AC attached; not charging"
[[ $BATT == *"; charging;"* ]] && COLOR=$GREEN
[[ $BATT != *"AC Power"* && ${PERCENT} -le 20 ]] && COLOR=$RED

sketchybar -m --set battery \
  icon="${PERCENT}%" \
  label="$GLYPH" \
  label.color=$COLOR
