#!/bin/sh
# SPDX-License-Identifier: MIT
#
# teeensy-xplained-nano-attiny104.sh (also known as super simple sample code)
# this code for ATtiny104 Xplained N will control the LED on PA5
#
# Copyright (C) 2026 Magnus Damm
#
# this script builds some bundled tiny example code to generate a binary
# which may be used to test execution via a debugger on the target
# see further down in the file for some AVR assembly source code
#
# set CROSS_COMPILE to point out the toolchain
# binutils 2.26.20160125 (bundled with avr-gcc 7.3.0) is known to work

# ATTINY104-XNANO makes use of an ATtiny104 MCU
# (an AVR Tiny core with 16 registers) = (AVRrc Core with BREAK instruction)
MCU=avrtiny

# Probe for required software components
for e in cat grep mktemp rm wc which ${CROSS_COMPILE}as ${CROSS_COMPILE}objcopy
do
    if [ -z `which $e` ]; then
        echo "unable to detect required software component $e, exiting" >&2
        exit 1;
    fi
done

# Check that CROSS_COMPILE actually points to an assembler for AVR
${CROSS_COMPILE}as -mmcu=${MCU} /dev/null -o /dev/null 2>/dev/null
if [ $? -ne 0 ]; then
    echo "Failed to detect AVR support in CROSS_COMPILE, exiting" >&2
    exit 1;
fi

cleanup() {
    rm -f "${t0}" "${t1}" 2>/dev/null
}

trap cleanup EXIT
t0=$(mktemp)
t1=$(mktemp)
for e in "${t0}" "${t1}"
do
    if [ -z "${e}" ]; then
        echo "Failed to create temporary file, exiting" >&2
        exit 1;
    fi
done

output_asm ()
{
cat <<EOF
  .text
  sbi 0x01, 5 /* set DDRA5 in DDRA register to configure PA5 as output */
EOF
if [ "${1}" == "off" ]; then
cat <<EOF
  sbi 0x02, 5 /* set PORTA5 in PORTA register to drive PA5 high */
EOF
else
cat <<EOF
  cbi 0x02, 5 /* clear PORTA5 in PORTA register to keep PA5 low (LED on) */
EOF
fi
cat <<EOF
end:
  rjmp end
  break /* optional, but tests MCU selection, most AVRrc cores lack break */
EOF
}

# turn on break-on-failure
set -e

output_asm $1 | ${CROSS_COMPILE}as -mmcu=${MCU} -o "${t0}"
${CROSS_COMPILE}objcopy "${t0}" -O ihex "${t1}"
cat "${t1}" # the contents come out on stdout, used as "file.hex" below

# use avrdude to program the device over USB
# avrdude version 8.3 is known to work
#
# (by default the LED is turned on by this software)
# (to disable the LED, pass "off" to this script)
# avrdude -p t104 -c xplainedmini_tpi -U flash:w:file.hex:i

