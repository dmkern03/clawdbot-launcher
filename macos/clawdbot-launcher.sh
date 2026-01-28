#!/bin/bash

# Clawdbot Gateway Launcher for macOS
# A background service for managing the Clawdbot Gateway

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SETTINGS_FILE="$HOME/.clawdbot-launcher/settings.json"
LOG_FILE="$HOME/.clawdbot-launcher/launcher.log"
PID_FILE="$HOME/.clawdbot-launcher/gateway.pid"

# Ensure directories exist
mkdir -p "$HOME/.clawdbot-launcher"

# Default settings
DEFAULT_DASHBOARD_URL="http://127.0.0.1:18789/"
DEFAULT_AUTO_RESTART=true
DEFAULT_CHECK_INTERVAL=5

# Load settings
load_settings() {
    if [[ -f "$SETTINGS_FILE" ]]; then
        DASHBOARD_URL=$(jq -r '.DashboardUrl // "'"$DEFAULT_DASHBOARD_URL"'"' "$SETTINGS_FILE" 2>/dev/null)
        AUTO_RESTART=$(jq -r '.AutoRestartEnabled // true' "$SETTINGS_FILE" 2>/dev/null)
        CHECK_INTERVAL=$(jq -r '.AutoRestartIntervalSeconds // 5' "$SETTINGS_FILE" 2>/dev/null)
    else
        DASHBOARD_URL="$DEFAULT_DASHBOARD_URL"
        AUTO_RESTART=$DEFAULT_AUTO_RESTART
        CHECK_INTERVAL=$DEFAULT_CHECK_INTERVAL
        save_settings
    fi
}

# Save settings
save_settings() {
    cat > "$SETTINGS_FILE" << EOF
{
    "DashboardUrl": "$DASHBOARD_URL",
    "AutoRestartEnabled": $AUTO_RESTART,
    "AutoRestartIntervalSeconds": $CHECK_INTERVAL
}
EOF
}

# Log message
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Start gateway
start_gateway() {
    if is_gateway_running; then
        log_message "Gateway already running"
        return 0
    fi
    
    log_message "Starting Clawdbot Gateway..."
    nohup clawdbot gateway --verbose >> "$LOG_FILE" 2>&1 &
    echo $! > "$PID_FILE"
    log_message "Gateway started with PID $(cat $PID_FILE)"
}

# Stop gateway
stop_gateway() {
    log_message "Stopping Clawdbot Gateway..."
    clawdbot gateway stop 2>/dev/null
    
    if [[ -f "$PID_FILE" ]]; then
        local pid=$(cat "$PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            kill "$pid" 2>/dev/null
        fi
        rm -f "$PID_FILE"
    fi
    
    # Also kill any remaining gateway processes
    pkill -f "clawdbot gateway" 2>/dev/null
    log_message "Gateway stopped"
}

# Check if gateway is running
is_gateway_running() {
    if [[ -f "$PID_FILE" ]]; then
        local pid=$(cat "$PID_FILE")
        if ps -p "$pid" > /dev/null 2>&1; then
            return 0
        fi
    fi
    
    # Check if any clawdbot gateway process exists
    pgrep -f "clawdbot gateway" > /dev/null 2>&1
    return $?
}

# Restart gateway
restart_gateway() {
    log_message "Restarting gateway..."
    stop_gateway
    sleep 1
    start_gateway
}

# Health check
health_check() {
    clawdbot health 2>&1
}

# Status check
status_check() {
    clawdbot status --all 2>&1
}

# Open dashboard
open_dashboard() {
    open "$DASHBOARD_URL"
}

# Open documentation
open_docs() {
    open "https://docs.molt.bot/"
}

# View logs
view_logs() {
    if command -v less &> /dev/null; then
        less +F "$LOG_FILE"
    else
        tail -f "$LOG_FILE"
    fi
}

# Auto-restart monitor (runs in background)
monitor_gateway() {
    load_settings
    while true; do
        if [[ "$AUTO_RESTART" == "true" ]] && ! is_gateway_running; then
            log_message "Gateway not running, auto-restarting..."
            start_gateway
            # Send notification
            osascript -e 'display notification "Gateway auto-restarted" with title "Clawdbot Gateway"' 2>/dev/null
        fi
        sleep "$CHECK_INTERVAL"
    done
}

# Show usage
show_usage() {
    echo "Clawdbot Gateway Launcher for macOS"
    echo ""
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  start       Start the gateway and monitor"
    echo "  stop        Stop the gateway"
    echo "  restart     Restart the gateway"
    echo "  status      Check if gateway is running"
    echo "  health      Run health check"
    echo "  dashboard   Open the Control UI in browser"
    echo "  docs        Open documentation in browser"
    echo "  logs        View logs (tail -f)"
    echo "  monitor     Run the auto-restart monitor (foreground)"
    echo ""
}

# Main entry point
case "${1:-help}" in
    start)
        load_settings
        start_gateway
        monitor_gateway &
        echo "Gateway started. Monitor running in background."
        ;;
    stop)
        stop_gateway
        echo "Gateway stopped."
        ;;
    restart)
        restart_gateway
        echo "Gateway restarted."
        ;;
    status)
        if is_gateway_running; then
            echo "Gateway is running"
            exit 0
        else
            echo "Gateway is not running"
            exit 1
        fi
        ;;
    health)
        health_check
        ;;
    dashboard)
        load_settings
        open_dashboard
        ;;
    docs)
        open_docs
        ;;
    logs)
        view_logs
        ;;
    monitor)
        monitor_gateway
        ;;
    help|--help|-h)
        show_usage
        ;;
    *)
        echo "Unknown command: $1"
        show_usage
        exit 1
        ;;
esac
