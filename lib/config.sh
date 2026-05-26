#!/usr/bin/env bash
# shellcheck shell=bash

toml_string() {
  local file="$1" key="$2" line
  line="$(grep -E "^[[:space:]]*${key}[[:space:]]*=" "$file" | head -n 1)" || return 1
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -E 's/^[^=]*=[[:space:]]*"([^"]*)".*/\1/'
}

toml_int() {
  local file="$1" key="$2" line
  line="$(grep -E "^[[:space:]]*${key}[[:space:]]*=" "$file" | head -n 1)" || return 1
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -E 's/^[^=]*=[[:space:]]*([0-9]+).*/\1/'
}

load_config() {
  local file="$1"
  [ -r "$file" ] || die "config not readable: $file"

  BACKUP_NAME="$(toml_string "$file" name)" || die "missing backup.name"
  SOURCE_DIR="$(toml_string "$file" source)" || die "missing backup.source"
  DEST_DIR="$(toml_string "$file" destination)" || die "missing backup.destination"
  LOCK_FILE="$(toml_string "$file" lock_file)" || die "missing backup.lock_file"
  RETAIN="$(toml_int "$file" retain)" || die "missing backup.retain"

  [ -n "$BACKUP_NAME" ] || die "backup.name is empty"
  [ -n "$SOURCE_DIR" ] || die "backup.source is empty"
  [ -n "$DEST_DIR" ] || die "backup.destination is empty"
  [ -n "$LOCK_FILE" ] || die "backup.lock_file is empty"
  is_uint "$RETAIN" || die "backup.retain must be a positive integer"
  [ "$RETAIN" -gt 0 ] || die "backup.retain must be greater than zero"

  SOURCE_DIR="${SOURCE_DIR%/}"
  DEST_DIR="${DEST_DIR%/}"
}
