#!/usr/bin/env bash
# Minimal local shim for pocket-island (reading mode helper not imported).
case "${1:-status}" in
  status) echo off ;;
  reapply) ;;
  on) echo on ;;
  off) echo off ;;
esac
exit 0
