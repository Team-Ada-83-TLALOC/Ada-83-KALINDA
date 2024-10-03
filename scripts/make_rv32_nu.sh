#!/bin/bash

  set -x
  cd $1/build_rv32


KALINDA_SRCS=" -I/home/vmo/gnat-riscv32/riscv32-elf/lib/gnat/zfp-rv32i/gnat -I$1../src  -I$1../src/api  -I$1../src/api_bdy  -I$1../src/finder  -I$1../src/impl_appl  -I$1../src/impl_sys  -I$1../src/hide  -I$1../src/linux_dep"
ADAC="../../../../gnat-riscv32/bin/riscv32-elf-gcc"

$ADAC  -c -gnat83  $KALINDA_SRCS    ../src/api_bdy/types.adb
$ADAC  -c -gnat83  $KALINDA_SRCS    ../src/api_bdy/memory.adb
$ADAC  -c -gnat83  $KALINDA_SRCS    ../src/api_bdy/kalinda.adb

#../../../../gnat-riscv32/bin/riscv32-elf-gcc -c -gnat83 $KALINDA_SRCS ../src/systeme.adb
