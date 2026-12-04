#!/bin/bash

  set -x

mkdir -p $(dirname $0)/build_x86_64_linux_fb
cd $(dirname $0)/build_x86_64_linux_fb

KALINDA_SRCS="-aI../src  -aI../src/api  -aI../src/api_bdy  -aI../src/finder  -aI../src/impl_sys  -aI../src/hide  -aI../src/x86_64_linux  -aI../src/x86_64_linux_fb"

gnatmake -a -D ../build_x86_64_linux_fb -o ../systeme_x86_64_linux_fb -v -g -gnat83 $KALINDA_SRCS -aO../build_x86_64_linux_fb ../src/systeme.adb -bargs -shared -largs -ldl
