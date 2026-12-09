#!/bin/sh
# Publishes the "site" folder to GitHub Pages (the gh-pages branch).
# Usage: sh tools/publish.sh   (after committing your changes on main)
set -e
cd "$(dirname "$0")/.."
git push origin main
git push origin "$(git subtree split --prefix site main)":refs/heads/gh-pages --force
