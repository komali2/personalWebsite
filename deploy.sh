#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Starting Personal Website deployment process...${NC}"

# Get FTP credentials from pass
echo -e "${YELLOW}Retrieving FTP credentials from pass...${NC}"
FTP_HOST=$(pass nearlyfreespeech.net/calebjaycom/sshhost)
FTP_USER=$(pass nearlyfreespeech.net/calebjaycom/sshusername)
FTP_PASS=$(pass nearlyfreespeech.net/calebjaycom/sshpassword)
PUBLIC_DIR="."

if [ -z "$FTP_HOST" ] || [ -z "$FTP_USER" ] || [ -z "$FTP_PASS" ]; then
  echo -e "${RED}Error: Could not retrieve complete FTP credentials from pass.${NC}"
  echo "Please ensure you have entries for nearlyfreespeech.net/calebjaycom/sshhost, sshusername, and sshpassword"
  exit 1
fi

# Create a temporary script for lftp
LFTP_SCRIPT=$(mktemp)

cat >"$LFTP_SCRIPT" <<EOF
# Set options
set sftp:auto-confirm yes
set net:max-retries 3
set net:timeout 10

# Connect to the server over SFTP (port 22)
open -u "$FTP_USER","$FTP_PASS" sftp://"$FTP_HOST"

# SFTP login already lands in the web root (/home/public), so no cd is needed

# Mirror the local directory to the remote server
# -R: reverse mirror (upload)
# --only-newer: skip files that are newer on the target
# --ignore-time: compare by size and checksum, not timestamp
# --parallel=5: upload 5 files simultaneously
# --verbose: show what's happening
mirror -R --only-newer --ignore-time --parallel=5 --verbose \
    -X .git/ -X .git \
    -X node_modules/ \
    -X .vscode/ \
    -X package.json -X package-lock.json \
    -X .gitignore -X .prettierrc -X README.md \
    -X deploy.sh \
    -X dev/ \
    "$PUBLIC_DIR/" .

# Exit
bye
EOF

# Upload files using lftp
echo -e "${YELLOW}Uploading files to NearlyFreeSpeech via SFTP...${NC}"
lftp -f "$LFTP_SCRIPT"

# Check if upload was successful
if [ $? -ne 0 ]; then
  echo -e "${RED}Error: SFTP upload failed.${NC}"
  rm "$LFTP_SCRIPT"
  exit 1
fi

# Clean up
rm "$LFTP_SCRIPT"

echo -e "${GREEN}Deployment completed successfully!${NC}"
