#!/bin/bash

  set -x

mkdir -p $(dirname $0)/build_x86_64_X11
cd $(dirname $0)/build_x86_64_X11

gcc -std=c11 -O2 -Wall -Wextra -pthread -c ../src/x86_64_X11/kalinda_x11.c -o kalinda_x11.o

KALINDA_SRCS="-aI../src  -aI../src/api  -aI../src/api_bdy  -aI../src/finder  -aI../src/impl_appl  -aI../src/impl_sys  -aI../src/hide  -aI../src/x86_64_linux -aI../src/x86_64_X11"

gnatmake -a -D ../build_x86_64_X11 -o ../systeme_x86_64_X11 -v -g -gnat83 $KALINDA_SRCS -aO../build_x86_64_X11 ../src/systeme.adb -largs kalinda_x11.o -lX11 -pthread
