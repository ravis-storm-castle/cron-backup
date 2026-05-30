#!/usr/bin/env bash
# shellcheck shell=bash

release_lock() {
  if [ -n "${LOCK_DIR:-}" ]; then
    rm -f "$LOCK_FILE"
    rmdir "$LOCK_DIR" 2>/dev/null || true
    LOCK_DIR=""
  fi
}

acquire_lock() {
  local lock_dir pid
  lock_dir="${LOCK_FILE}.d"
  if mkdir "$lock_dir" 2>/dev/null; then
    printf '%s\n' "$$" > "$LOCK_FILE"
    LOCK_DIR="$lock_dir"
    trap 'release_lock' EXIT INT TERM
    return 0
  fi
  pid=""
  if [ -f "$LOCK_FILE" ]; then
    pid="$(cat "$LOCK_FILE" 2>/dev/null || true)"
  fi
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    die "another backup is running (pid $pid)"
  fi
  rm -f "$LOCK_FILE"
  rmdir "$lock_dir" 2>/dev/null || true
  mkdir "$lock_dir" 2>/dev/null || die "cannot acquire lock: $lock_dir"
  printf '%s\n' "$$" > "$LOCK_FILE"
  LOCK_DIR="$lock_dir"
  trap 'release_lock' EXIT INT TERM
}

prune_archives() {
  local keep="$1" old
  find "$DEST_DIR" -maxdepth 1 -type f -name "${BACKUP_NAME}-*.tar.gz" -print | sort -r | tail -n +$((keep + 1)) | while IFS= read -r old; do
    rm -f "$old"
    log "pruned $(basename "$old")"
  done
}

create_archive() {
  local stamp archive tmp
  stamp="$(date -u +%Y%m%dT%H%M%SZ)"
  archive="$DEST_DIR/${BACKUP_NAME}-${stamp}.tar.gz"
  tmp="${archive}.part"
  log "archiving $SOURCE_DIR"
  tar -czf "$tmp" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" || die "tar failed"
  mv "$tmp" "$archive" || die "cannot finalize archive"
  log "wrote $archive"
}

run_backup() {
  require_cmd tar
  require_cmd date
  [ -d "$SOURCE_DIR" ] || die "source not found: $SOURCE_DIR"
  mkdir -p "$DEST_DIR" || die "cannot create destination: $DEST_DIR"
  acquire_lock
  create_archive
  prune_archives "$RETAIN"
}
