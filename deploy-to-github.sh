#!/bin/bash
# Deploy useful scripts to GitHub
# This script creates a new GitHub repository and pushes the scripts

set -e

REPO_NAME="useful-scripts"
GITHUB_USERNAME="debabratamaitra898"  # Change this to your GitHub username

echo "=== Deploying to GitHub ==="
echo "Repository: $GITHUB_USERNAME/$REPO_NAME"
echo ""

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    echo "GitHub CLI (gh) is not installed."
    echo "Please install it: https://cli.github.com/"
    echo ""
    echo "Alternative: Create repo manually and run:"
    echo "  cd scripts"
    echo "  git init"
    echo "  git add ."
    echo "  git commit -m 'Add n8n deployment script with task runners'"
    echo "  git branch -M main"
    echo "  git remote add origin https://github.com/$GITHUB_USERNAME/$REPO_NAME.git"
    echo "  git push -u origin main"
    exit 1
fi

# Navigate to scripts directory
cd scripts

# Initialize git if not already done
if [ ! -d ".git" ]; then
    git init
    echo "Initialized git repository"
fi

# Add files
git add .
echo "Added files to git"

# Commit
git commit -m "Add n8n deployment script with task runners

- Fixes n8n external task runners becoming unresponsive
- Implements proper health check before starting runners
- Supports both JavaScript and Python Code nodes
- Includes configuration options and troubleshooting guide" || echo "No changes to commit"

# Create GitHub repo and push
echo "Creating GitHub repository..."
gh repo create $REPO_NAME --public --description "Collection of useful deployment and utility scripts" --source=. --push

echo ""
echo "=== Deployment Complete ==="
echo "Repository URL: https://github.com/$GITHUB_USERNAME/$REPO_NAME"
echo ""
echo "The n8n deployment script is now available at:"
echo "https://github.com/$GITHUB_USERNAME/$REPO_NAME/blob/main/n8n-deploy-with-runners.sh"