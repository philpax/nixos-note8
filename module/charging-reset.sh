#!/bin/sh
# Sets the MAX77865 to 500 mA input current and 500 mA charge current.
device=$(ls -d /sys/bus/i2c/devices/*-0069 2>/dev/null | head -n1)
[ -n "$device" ] || exit 0
bus=$(basename "$device")
bus=${bus%-0069}

set_field() { # register, value, bits to keep
	old=$(i2cget -y -f "$bus" 0x69 "$1") || exit 1
	i2cset -y -f "$bus" 0x69 "$1" $(((old & $3) | $2))
}

set_field 0xc0 20 0x80 # CHGIN_ILIM, 25 mA steps
set_field 0xb9 10 0xc0 # CHG_CC, 50 mA steps
rm -f /run/greatlte-charging
