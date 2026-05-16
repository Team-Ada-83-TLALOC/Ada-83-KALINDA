#!/bin/bash

  set -x
  cd $(dirname $0)/build_x86_64_linux


IDE_SRCS="-aI../src/ide   -aI../src  -aI../src/api  -aI../src/api_bdy  -aI../src/impl_appl  -aI../src/impl_sys  -aI../src/hide  -aI../src/x86_64_linux"

gnatmake -a -D ../build_x86_64_linux -o ../ide_x86_64_linux -v -g -gnat83 $IDE_SRCS -aO../build_x86_64_linux ../src/ide.adb
