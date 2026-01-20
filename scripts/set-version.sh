#!/bin/bash
# Set the Terminaut version (for releases)
# Usage: ./scripts/set-version.sh 1.1.0

set -e

if [ -z "$1" ]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 1.1.0"
    exit 1
fi

VERSION="$1"

# Validate format (X.Y.Z)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Error: Version must be in X.Y.Z format (e.g., 1.1.0)"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
VERSION_FILE="$PROJECT_DIR/.terminaut-version"

echo "$VERSION" > "$VERSION_FILE"
echo "Version set to $VERSION"
echo "Run ./scripts/bump-version.sh to see: v$VERSION (build)"
