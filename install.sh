#!/bin/bash
# Copy the plugin into the Omarchy plugins dir (symlinks are rejected by the validator).
set -e
dst=~/.config/omarchy/plugins/oxidiu.omapowerdraw
mkdir -p "$dst"
cp -a BarWidget.qml manifest.json sample.py ChipButton.qml HistChart.qml i18n "$dst"/
omarchy plugin validate "$dst"
