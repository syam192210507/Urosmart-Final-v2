#!/bin/bash

# Setup script for automating federated learning training
# This adds a cron job to run training periodically

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAINING_SCRIPT="$SCRIPT_DIR/run_training.sh"

echo "========================================="
echo "Federated Learning Cron Setup"
echo "========================================="
echo ""

# Check if run_training.sh exists
if [ ! -f "$TRAINING_SCRIPT" ]; then
    echo "❌ Error: run_training.sh not found at $TRAINING_SCRIPT"
    exit 1
fi

# Make sure run_training.sh is executable
chmod +x "$TRAINING_SCRIPT"

echo "Current crontab entries:"
crontab -l 2>/dev/null || echo "(No existing crontab)"
echo ""

echo "Choose training frequency:"
echo "1) Every hour"
echo "2) Every 6 hours"
echo "3) Every 12 hours"
echo "4) Daily at 2 AM"
echo "5) Custom"
echo ""

read -p "Enter choice (1-5): " choice

case $choice in
    1)
        CRON_SCHEDULE="0 * * * *"
        DESCRIPTION="every hour"
        ;;
    2)
        CRON_SCHEDULE="0 */6 * * *"
        DESCRIPTION="every 6 hours"
        ;;
    3)
        CRON_SCHEDULE="0 */12 * * *"
        DESCRIPTION="every 12 hours"
        ;;
    4)
        CRON_SCHEDULE="0 2 * * *"
        DESCRIPTION="daily at 2 AM"
        ;;
    5)
        read -p "Enter cron schedule (e.g., '0 */3 * * *'): " CRON_SCHEDULE
        DESCRIPTION="custom schedule"
        ;;
    *)
        echo "❌ Invalid choice"
        exit 1
        ;;
esac

CRON_JOB="$CRON_SCHEDULE $TRAINING_SCRIPT"

echo ""
echo "Adding cron job: $DESCRIPTION"
echo "Schedule: $CRON_SCHEDULE"
echo "Command: $TRAINING_SCRIPT"
echo ""

# Add to crontab
(crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -

if [ $? -eq 0 ]; then
    echo "✅ Cron job added successfully!"
    echo ""
    echo "Updated crontab:"
    crontab -l | grep -F "$TRAINING_SCRIPT"
    echo ""
    echo "Training will run $DESCRIPTION"
    echo "Logs will be saved to: $SCRIPT_DIR/logs/"
else
    echo "❌ Failed to add cron job"
    exit 1
fi

# Test the script
echo ""
read -p "Do you want to run a test now? (y/n): " test_choice
if [ "$test_choice" = "y" ] || [ "$test_choice" = "Y" ]; then
    echo "Running test..."
    "$TRAINING_SCRIPT"
    echo ""
    echo "Check the log file at: $SCRIPT_DIR/logs/"
fi
