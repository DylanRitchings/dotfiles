#!/bin/bash
# Design tokens shared by sketchybarrc and the plugins (macOS dark system colours,
# SF Pro + SF Symbols). Change the look here, not in the scripts.

BAR_HEIGHT=34     # even: pills (centred at height/2) sit exactly mid-bar
PILL_HEIGHT=23     # odd, so it centres exactly in the 33pt bar
RADIUS=6           # pills
POPUP_RADIUS=10

BAR=0xFF000000         # bar stays opaque black
SURFACE=0xFF1C1C1E     # pills
SURFACE_HI=0xFF3A3A3C  # active pill
POPUP_BG=0xE61C1C1E    # popups: slightly translucent, blurred
BORDER=0xFF38383A
TEXT=0xFFF5F5F7
TEXT_2=0xFF98989D      # secondary: values, shortcuts
TEXT_3=0xFF636366      # tertiary: empty spaces, headers, hints
ACCENT=0xFF0A84FF
GREEN=0xFF30D158
RED=0xFFFF453A

FONT="SF Pro"
# Bar text is 14pt: sketchybar rounds text to whole points, and at 14pt in the 34pt
# bar the caps, digits, app icons and symbols all centre exactly on the bar's middle
# (17.0pt, measured); at 13pt they sat 0.5pt low. Popups use 13pt.
BAR_TEXT_FONT="$FONT:Medium:14.0"
BAR_BOLD_FONT="$FONT:Semibold:14.0"
APP_FONT="sketchybar-app-font:Regular:14.0"
SYMBOL_FONT="$FONT:Medium:14.0"
TEXT_FONT="$FONT:Medium:13.0"
SMALL_FONT="$FONT:Semibold:11.0"

# SF Symbols (private-use codepoints in SF Pro)
SF_APPLE=􀣺
SF_CHEVRON_LEFT=􀆉
SF_CONTROL_CENTRE=􀜊
SF_GAUGE=􁐚
SF_LAYOUT=􀇷  # square.grid.2x2

# Every popup looks the same: pass "${POPUP_STYLE[@]}" to --set <item>
POPUP_STYLE=(popup.background.color=$POPUP_BG
             popup.background.border_color=$BORDER
             popup.background.border_width=1
             popup.background.corner_radius=$POPUP_RADIUS
             popup.blur_radius=30
             popup.y_offset=4
             popup.height=30)

# Right-side status icons: one size, centred in a fixed width (SF Symbols draw wider
# than their advance, so auto width clips them). Each item sets icon.width to its
# glyph's ink width + STATUS_GAP, which spaces all the glyphs STATUS_GAP apart.
STATUS_GAP=12
STATUS_ICON=(icon.font="$SYMBOL_FONT" icon.align=center
             icon.padding_left=0 icon.padding_right=0 label.drawing=off
             padding_left=0 padding_right=0)

# Popup row: primary text in icon, secondary in label. Pass after --set <row>.
ROW_STYLE=(icon.font="$TEXT_FONT" icon.color=$TEXT icon.padding_left=14 icon.padding_right=10
           label.font="$TEXT_FONT" label.color=$TEXT_2 label.padding_right=14)
