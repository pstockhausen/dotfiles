welcome(){
    if type -P welcome &>/dev/null; then
        command welcome
    elif type -P welcome.py &>/dev/null; then
        welcome.py
    fi
}

# Use bash version by default
alias welcome=bash_welcome

_work_hours_remaining(){
    # Working hours: 8.5h total (30min lunch), so 8h net work time
    local work_seconds=$((8 * 3600 + 30 * 60))  # 8.5 hours in seconds

    # Find first login of today from `last`
    # Match by day-of-week, month, and day number (handles single-digit dates with double space)
    local dow month mday
    dow=$(date +"%a")
    month=$(date +"%b")
    mday=$(date +"%e" | tr -d ' ')  # strip leading space for single-digit days

    local first_login_time
    first_login_time=$(last -F 2>/dev/null | grep "^${USER:-$(whoami)}" | awk \
        -v dow="$dow" -v mon="$month" -v day="$mday" '
        {
            # Normalize multiple spaces so fields are predictable
            # After norm: user pts/N DOW MON day time year ...
            gsub(/ +/, " ")
            split($0, f, " ")
            if (f[3] == dow && f[4] == mon && f[5]+0 == day+0) print f[6]
        }
    ' | tail -n1)

    if [[ -z "$first_login_time" ]]; then
        echo "work hours: unknown (no login record)"
        return
    fi

    local start_epoch
    start_epoch=$(date -d "today $first_login_time" +%s 2>/dev/null)
    if [[ -z "$start_epoch" ]]; then
        echo "work hours: unknown"
        return
    fi

    local now_epoch
    now_epoch=$(date +%s)
    local elapsed=$(( now_epoch - start_epoch ))
    local remaining=$(( work_seconds - elapsed ))

    if (( remaining <= 0 )); then
        local overrun=$(( -remaining ))
        local over_h=$(( overrun / 3600 ))
        local over_m=$(( (overrun % 3600) / 60 ))
        printf "OVERTIME: +%dh%02dm (started %s)" "$over_h" "$over_m" "$first_login_time"
    else
        local rem_h=$(( remaining / 3600 ))
        local rem_m=$(( (remaining % 3600) / 60 ))
        printf "WORK LEFT: %dh%02dm (started %s)" "$rem_h" "$rem_m" "$first_login_time"
    fi
}

bash_welcome(){
    # Get last login info, fallback if not available
    local last_access
    last_access=$(last | head -n2 | tail -n1 | sed 's/[^ ]\+ \+[^ ]\+ \+[^ ]\+ \+//;s/ *$//')
    [[ -z "$last_access" ]] && last_access="No previous login found"

    local uptime_info="UPTIME: $(uptime -p)"
    local work_info
    work_info=$(_work_hours_remaining)
    local msg="Welcome Pablo - your last access was $last_access"

    # Weather (Potsdam, Germany)
    local weather
    weather=$(curl -s --max-time 3 "wttr.in/Potsdam?format=3" 2>/dev/null)
    [[ -z "$weather" ]] && weather="Weather: unavailable"

    # SAP stock price (DAX: SAP.DE) via Yahoo Finance
    local sap_price
    local sap_raw
    local sap_raw
    sap_raw=$(curl -s --max-time 3 -H "User-Agent: Mozilla/5.0" \
        "https://query2.finance.yahoo.com/v8/finance/chart/SAP.DE?interval=1d&range=2d" \
        2>/dev/null)
    sap_price=$(printf '%s' "$sap_raw" | grep -o '"regularMarketPrice":[0-9]*\.[0-9]*' | head -1 | cut -d: -f2)
    local sap_prev sap_currency
    sap_prev=$(printf '%s' "$sap_raw" | grep -o '"chartPreviousClose":[0-9]*\.[0-9]*' | head -1 | cut -d: -f2)
    sap_currency=$(printf '%s' "$sap_raw" | grep -o '"currency":"[^"]*"' | head -1 | cut -d'"' -f4)
    if [[ -n "$sap_price" ]]; then
        local sap_arrow=""
        if [[ -n "$sap_prev" && "$sap_prev" != "0" ]]; then
            local sap_change
            sap_change=$(awk "BEGIN {printf \"%.2f\", (($sap_price - $sap_prev) / $sap_prev) * 100}")
            local sap_abs sap_sign
            sap_abs=$(awk "BEGIN {x=$sap_change; if(x<0) x=-x; printf \"%.2f\", x}")
            sap_sign=${sap_change%.*}

            # Boldness: dim (<1%), normal (1-2%), bold (>=2%)
            local sap_bold
            sap_bold=$(awk "BEGIN {
                x=$sap_abs
                if (x >= 2.0)      print \"\033[1m\"
                else if (x >= 1.0) print \"\033[22m\"
                else               print \"\033[2m\"
            }")

            if (( sap_sign > 0 )); then
                sap_arrow="${sap_bold}↑ +${sap_change}% (1d)\033[0m"
            elif (( sap_sign < 0 )); then
                sap_arrow="${sap_bold}↓ ${sap_change}% (1d)\033[0m"
            else
                sap_arrow="- ${sap_change}% (1d)"
            fi
        fi
        sap_price="SAP: ${sap_price} ${sap_currency:-EUR} ${sap_arrow}"
    else
        sap_price="SAP: unavailable"
    fi

    local charmap="!\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_\`abcdefghijklmnopqrstuvwxyz{|}~ \t\n"

    local color_on="\033[1;33m"      # Yellow for welcome
    local color_pipe="\033[0;30m"    # Black for pipe
    local color_uptime="\033[1;36m"  # Bold cyan for uptime
    local color_work="\033[1;32m"    # Bold green for work hours
    local color_overtime="\033[1;31m" # Bold red for overtime
    local color_weather="\033[1;35m" # Bold magenta for weather
    local color_stock="\033[1;34m"   # Bold blue for stock
    local color_off="\033[0m"

    # Determine work color based on overtime
    local work_color="$color_work"
    [[ "$work_info" == OVERTIME* ]] && work_color="$color_overtime"

    # Line 1: welcome message (animated)
    printf "$color_on"
    for ((i=0; i<${#msg}; i++)); do
        local char="${msg:i:1}"
        printf " "
        local j=0
        while true; do
            local out_char
            if [ $j -gt 2 ]; then
                out_char=$char
            else
                out_char=${charmap:$((RANDOM%${#charmap})):1}
            fi
            printf "\\b%s" "$out_char"
            sleep 0.0005
            [ "$out_char" = "$char" ] && break
            ((j+=1))
        done
    done
    printf "$color_off\n"

    # Line 2: uptime | work left
    printf "${color_uptime}%s${color_off}" "$uptime_info"
    printf "${color_pipe} | ${color_off}"
    printf "${work_color}%s${color_off}\n" "$work_info"

    # Line 3: weather | SAP stock
    printf "${color_weather}%s${color_off}" "$weather"
    printf "${color_pipe} | ${color_off}"
    printf "${color_stock}%b${color_off}\n" "$sap_price"
}
