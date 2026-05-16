#!/bin/bash

  set -x
  cd $1/build_linux


KALINDA_SRCS="-aI$1/src  -aI$1/src/api  -aI$1/src/api_bdy  -aI$1/src/impl_appl  -aI$1/src/impl_sys  -aI$1/src/hide  -aI$1/src/linux_dep"

gnatmake -D $1/build_linux -o $1/test_kalinda -v -g -gnat83 $KALINDA_SRCS -aO$1/build_linux $1/src/test_kalinda.adb
