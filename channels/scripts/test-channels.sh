#!/bin/bash
# test-channels.sh - Test suite for channels skill
# Usage: test-channels.sh [--cleanup]
#
# Runs all tests in a temporary directory, validates operations work correctly.
# Use --cleanup to remove test directory even on success.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR=$(mktemp -d)
CLEANUP_ON_SUCCESS="${1:-}"
TESTS_PASSED=0
TESTS_FAILED=0

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

cleanup() {
  if [[ -d "$TEST_DIR" ]]; then
    rm -rf "$TEST_DIR"
  fi
}

# Cleanup on exit if requested or on failure
trap 'if [[ $TESTS_FAILED -gt 0 ]] || [[ "$CLEANUP_ON_SUCCESS" == "--cleanup" ]]; then cleanup; fi' EXIT

log_test() {
  echo -e "${YELLOW}TEST:${NC} $1"
}

log_pass() {
  echo -e "${GREEN}PASS:${NC} $1"
  TESTS_PASSED=$((TESTS_PASSED + 1))
}

log_fail() {
  echo -e "${RED}FAIL:${NC} $1"
  TESTS_FAILED=$((TESTS_FAILED + 1))
}

assert_file_exists() {
  if [[ -f "$1" ]]; then
    log_pass "File exists: $1"
  else
    log_fail "File missing: $1"
  fi
}

assert_dir_exists() {
  if [[ -d "$1" ]]; then
    log_pass "Directory exists: $1"
  else
    log_fail "Directory missing: $1"
  fi
}

assert_json_field() {
  local file="$1"
  local field="$2"
  local expected="$3"
  local actual=$(jq -r "$field" "$file" 2>/dev/null)
  
  if [[ "$actual" == "$expected" ]]; then
    log_pass "JSON $file $field == $expected"
  else
    log_fail "JSON $file $field: expected '$expected', got '$actual'"
  fi
}

assert_file_contains() {
  if grep -q "$2" "$1" 2>/dev/null; then
    log_pass "File $1 contains '$2'"
  else
    log_fail "File $1 does not contain '$2'"
  fi
}

echo "========================================"
echo "Channels Skill Test Suite"
echo "========================================"
echo ""
echo "Test directory: $TEST_DIR"
echo ""

# Set test environment
export ASSISTANTS_HOME="$TEST_DIR"

# ========================================
# TEST 1: Manual Setup (simulating what channel-setup.sh does)
# ========================================
log_test "1. Manual setup (create structure)"

mkdir -p "$TEST_DIR"/{channels,agents,transcripts,archives,daily}
mkdir -p "$TEST_DIR/channels/general/commits"

TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

cat > "$TEST_DIR/config.json" << EOF
{
  "version": 1,
  "created": "$TIMESTAMP",
  "docsFormat": "absolute",
  "docsBasePath": null
}
EOF

cat > "$TEST_DIR/channels/_registry.json" << EOF
{
  "version": 1,
  "created": "$TIMESTAMP",
  "channels": {
    "#general": {
      "path": "general",
      "description": "Main coordination channel",
      "type": "root",
      "parent": null,
      "status": "active"
    }
  }
}
EOF

cat > "$TEST_DIR/channels/general/channel.json" << EOF
{
  "name": "#general",
  "description": "Main coordination channel",
  "type": "root",
  "parent": null,
  "status": "active",
  "created": "$TIMESTAMP",
  "workdir": null,
  "docs": [],
  "lastCommit": null,
  "activeAgents": ["testagent"]
}
EOF

cat > "$TEST_DIR/channels/general/context.md" << EOF
# #general — Context

Test channel.
EOF

cat > "$TEST_DIR/agents/testagent.json" << EOF
{
  "name": "testagent",
  "host": "testhost",
  "currentChannel": "#general",
  "lastActive": "$TIMESTAMP",
  "capabilities": []
}
EOF

assert_file_exists "$TEST_DIR/config.json"
assert_file_exists "$TEST_DIR/channels/_registry.json"
assert_file_exists "$TEST_DIR/channels/general/channel.json"
assert_file_exists "$TEST_DIR/agents/testagent.json"
assert_dir_exists "$TEST_DIR/channels/general/commits"

echo ""

# ========================================
# TEST 2: channel-list.sh
# ========================================
log_test "2. channel-list.sh"

OUTPUT=$("$SCRIPT_DIR/channel-list.sh" 2>&1)
if echo "$OUTPUT" | grep -q "#general"; then
  log_pass "channel-list shows #general"
else
  log_fail "channel-list does not show #general"
fi

echo ""

# ========================================
# TEST 3: channel-branch.sh
# ========================================
log_test "3. channel-branch.sh"

"$SCRIPT_DIR/channel-branch.sh" general test-project "Test project branch" >/dev/null

assert_dir_exists "$TEST_DIR/channels/test-project"
assert_file_exists "$TEST_DIR/channels/test-project/channel.json"
assert_file_exists "$TEST_DIR/channels/test-project/context.md"
assert_dir_exists "$TEST_DIR/channels/test-project/commits"
assert_json_field "$TEST_DIR/channels/test-project/channel.json" ".parent" "#general"
assert_json_field "$TEST_DIR/channels/test-project/channel.json" ".status" "active"
assert_file_contains "$TEST_DIR/channels/test-project/context.md" "Parent.*#general"

# Verify registry updated
assert_json_field "$TEST_DIR/channels/_registry.json" '.channels["#test-project"].parent' "#general"

echo ""

# ========================================
# TEST 4: channel-branch.sh (nested)
# ========================================
log_test "4. channel-branch.sh (nested branch)"

"$SCRIPT_DIR/channel-branch.sh" test-project test-project-feature "Feature branch" >/dev/null

assert_dir_exists "$TEST_DIR/channels/test-project-feature"
assert_json_field "$TEST_DIR/channels/test-project-feature/channel.json" ".parent" "#test-project"

echo ""

# ========================================
# TEST 5: channel-commit.sh
# ========================================
log_test "5. channel-commit.sh"

"$SCRIPT_DIR/channel-commit.sh" test-project "Initial work completed" >/dev/null

# Find the commit file
COMMIT_FILE=$(ls "$TEST_DIR/channels/test-project/commits/"*.md 2>/dev/null | head -1)
if [[ -n "$COMMIT_FILE" && -f "$COMMIT_FILE" ]]; then
  log_pass "Commit file created"
  assert_file_contains "$COMMIT_FILE" "Initial work completed"
else
  log_fail "No commit file created"
fi

# Check lastCommit updated
LAST_COMMIT=$(jq -r '.lastCommit' "$TEST_DIR/channels/test-project/channel.json")
if [[ "$LAST_COMMIT" != "null" && -n "$LAST_COMMIT" ]]; then
  log_pass "lastCommit field updated: $LAST_COMMIT"
else
  log_fail "lastCommit field not updated"
fi

echo ""

# ========================================
# TEST 6: channel-checkout.sh
# ========================================
log_test "6. channel-checkout.sh"

"$SCRIPT_DIR/channel-checkout.sh" testagent test-project >/dev/null

assert_json_field "$TEST_DIR/agents/testagent.json" ".currentChannel" "#test-project"

echo ""

# ========================================
# TEST 7: channel-merge.sh
# ========================================
log_test "7. channel-merge.sh"

# First commit to the feature branch
"$SCRIPT_DIR/channel-commit.sh" test-project-feature "Feature work done" >/dev/null

# Merge it
"$SCRIPT_DIR/channel-merge.sh" test-project-feature >/dev/null

# Check status changed to merged
assert_json_field "$TEST_DIR/channels/test-project-feature/channel.json" ".status" "merged"

# Check mergedAt is set
MERGED_AT=$(jq -r '.mergedAt' "$TEST_DIR/channels/test-project-feature/channel.json")
if [[ "$MERGED_AT" != "null" && -n "$MERGED_AT" ]]; then
  log_pass "mergedAt field set: $MERGED_AT"
else
  log_fail "mergedAt field not set"
fi

# Check archive created
ARCHIVE_FILE=$(ls "$TEST_DIR/archives/test-project-feature_"*.md 2>/dev/null | head -1)
if [[ -n "$ARCHIVE_FILE" && -f "$ARCHIVE_FILE" ]]; then
  log_pass "Archive file created: $(basename "$ARCHIVE_FILE")"
  assert_file_contains "$ARCHIVE_FILE" "Merged to.*#test-project"
else
  log_fail "No archive file created"
fi

# Check parent context.md updated
assert_file_contains "$TEST_DIR/channels/test-project/context.md" "Merged.*#test-project-feature"

# Check registry updated
assert_json_field "$TEST_DIR/channels/_registry.json" '.channels["#test-project-feature"].status' "merged"

echo ""

# ========================================
# TEST 8: Error handling - branch already exists
# ========================================
log_test "8. Error handling - branch already exists"

ERROR_OUTPUT=$("$SCRIPT_DIR/channel-branch.sh" general test-project "Duplicate" 2>&1 || true)
if echo "$ERROR_OUTPUT" | grep -q "already exists"; then
  log_pass "Correctly rejects duplicate channel"
else
  log_fail "Did not reject duplicate channel (output: $ERROR_OUTPUT)"
fi

echo ""

# ========================================
# TEST 9: Error handling - invalid channel name
# ========================================
log_test "9. Error handling - invalid channel name"

ERROR_OUTPUT=$("$SCRIPT_DIR/channel-branch.sh" general "test/invalid" "Invalid name" 2>&1 || true)
if echo "$ERROR_OUTPUT" | grep -q "must contain only"; then
  log_pass "Correctly rejects invalid channel name"
else
  log_fail "Did not reject invalid channel name (output: $ERROR_OUTPUT)"
fi

echo ""

# ========================================
# TEST 10: Error handling - merge root channel
# ========================================
log_test "10. Error handling - merge root channel"

ERROR_OUTPUT=$("$SCRIPT_DIR/channel-merge.sh" general 2>&1 || true)
if echo "$ERROR_OUTPUT" | grep -q "cannot merge root"; then
  log_pass "Correctly rejects merging root channel"
else
  log_fail "Did not reject merging root channel (output: $ERROR_OUTPUT)"
fi

echo ""

# ========================================
# SUMMARY
# ========================================
echo "========================================"
echo "Test Summary"
echo "========================================"
echo -e "${GREEN}Passed:${NC} $TESTS_PASSED"
echo -e "${RED}Failed:${NC} $TESTS_FAILED"
echo ""

if [[ $TESTS_FAILED -eq 0 ]]; then
  echo -e "${GREEN}All tests passed!${NC}"
  if [[ "$CLEANUP_ON_SUCCESS" == "--cleanup" ]]; then
    echo ""
    echo "Test directory cleaned up."
  else
    echo ""
    echo "Test directory preserved at: $TEST_DIR"
    echo "Run with --cleanup to auto-remove on success"
  fi
  exit 0
else
  echo -e "${RED}Some tests failed.${NC}"
  echo ""
  echo "Test directory preserved for inspection: $TEST_DIR"
  exit 1
fi
