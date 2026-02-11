#!/bin/bash

# Federated Learning Auto-Training Script
# This script runs server_train.py and logs output

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$SCRIPT_DIR/logs"
LOG_FILE="$LOG_DIR/fl_training_$(date +%Y%m%d).log"

# Create logs directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Log start time
echo "========================================" >> "$LOG_FILE"
echo "FL Training started at $(date)" >> "$LOG_FILE"
echo "========================================" >> "$LOG_FILE"

# Change to script directory
cd "$SCRIPT_DIR"

# Run the training script and capture output
python3 server_train.py >> "$LOG_FILE" 2>&1

# Log completion
echo "Completed at $(date)" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"

# Optional: Keep only last 30 days of logs
find "$LOG_DIR" -name "fl_training_*.log" -mtime +30 -delete
