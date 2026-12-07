#!/bin/sh

for arg in "$@"; do
  case "$arg" in
    --prefix=*) prefix="${arg#*=}" ;;
    --greeting=*) greeting="${arg#*=}" ;;
  esac
done

printf 'all:\n\ninstall:\n\tmkdir -p %s/share\n\tprintf %s > %s/share/greeting.txt\n' "$prefix" "$greeting" "$prefix" > Makefile
