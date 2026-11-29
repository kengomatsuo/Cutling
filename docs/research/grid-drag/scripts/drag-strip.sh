#!/bin/bash
# drag-strip.sh <video> <t0 s> <seconds> <fps> <columns> <rows> <out.png> [crop y px] [crop h px]
# One contact sheet of a recording's frames (taken from the video's own timestamps), cropped to the grid, in reading order.
v=$1; t0=$2; len=$3; fps=$4; cols=$5; rows=$6; out=$7; cy=${8:-380}; ch=${9:-1900}
ffmpeg -v error -y -ss "$t0" -t "$len" -i "$v" -vf "fps=$fps,crop=1320:$ch:0:$cy,scale=150:-1,tile=${cols}x${rows}" -frames:v 1 "$out"
