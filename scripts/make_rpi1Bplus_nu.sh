#!/bin/bash

  set -x
  cd $1/build_rpi1Bplus_nu


KALINDA_SRCS="-aI$1/src  -aI$1/src/api  -aI$1/src/api_bdy  -aI$1/src/finder  -aI$1/src/impl_appl  -aI$1/src/impl_sys  -aI$1/src/hide  -aI$1/src/rpi1Bplus_nu"

arm-linux-gnueabi-gnatmake -D $1/build_rpi1Bplus_nu -o $1/systeme_rpi1Bplus_nu -v -g -gnat83 $KALINDA_SRCS -aO$1/build_rpi1Bplus_nu $1/src/systeme.adb
