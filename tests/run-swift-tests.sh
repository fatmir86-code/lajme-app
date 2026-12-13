#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
scratch_dir=$(mktemp -d)
trap 'rm -rf "$scratch_dir"' EXIT

echo "=== Story Grouping Tests ==="
swiftc Lajme/Models/Article.swift tests/StoryGroupingTests.swift -o "$scratch_dir/story-tests"
"$scratch_dir/story-tests"

echo ""
echo "=== Feed Ranking Tests ==="
swiftc Lajme/Models/Article.swift Lajme/Services/FeedRankingEngine.swift tests/FeedRankingTests.swift -o "$scratch_dir/ranking-tests"
"$scratch_dir/ranking-tests"

echo ""
echo "All tests passed."
