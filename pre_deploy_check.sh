4#!/bin/bash

# Function to print error and exit
 function exit_with_error() {
    echo "Error: $1"
    exit 1
}

# Get just the directory name (basename)
function get_service_name() {
    basename "$1"
}

# Determine the version of the service
function get_service_version() {
    local service_path="$1"

    if [[ -f "$service_path/version.txt" ]]; then
        cat "$service_path/version.txt"
    elif [[ -f "$service_path/package.json" ]]; then
        ./jq.exe -r '.version // empty' "$service_path/package.json"
    else
        echo "unknown"
    fi
}

# Mock API call to check artifact status
function check_artifact_status() {
    local service_name="$1"
    local version="$2"

    if [[ "$version" == "unknown" ]]; then 	
	echo "n/a"
	return
    fi

    local response
    response=$(curl -s --fail "https://api.mockrepo.com/check-artifact/${service_name}/${version}")

    if [[ $? -ne 0 ]]; then
        echo "error_checking_artifact"
        return
    fi

    status=$(echo "$response" | jq -r '.status // "error_checking_artifact"')
    
    case "$status" in
        available|unavailable)
            echo "$status"
            ;;
        *)
            echo "error_checking_artifact"
            ;;
    esac
}

# Process one microservice directory
function process_service() {
    local service_path="$1"

    if [[ ! -d "$service_path" ]]; then
        echo "Service: $(get_service_name "$service_path")"
        echo "Version: unknown"
        echo "Artifact: error_checking_artifact (Directory not found)"
        echo "------------------------------------"
        return
    fi

    local name=$(get_service_name "$service_path")
    local version=$(get_service_version "$service_path")
    local artifact_status=$(check_artifact_status "$name" "$version")

    echo "Service: $name"
    echo "Version: $version"
    echo "Artifact: $artifact_status"
    echo "------------------------------------"
}

# Main script execution
manifest_file="$1"

if [[ -z "$manifest_file" ]]; then
    exit_with_error "Usage: $0 <manifest_file>"
fi

if [[ ! -f "$manifest_file" ]]; then
    exit_with_error "Manifest file not found: $manifest_file"
fi

echo "Service Pre-Deployment Check Report:"
echo "===================================="

while IFS= read -r service_path || [[ -n "$service_path" ]]; do
    [[ -z "$service_path" || "$service_path" == \#* ]] && continue
    process_service "$service_path"
done < "$manifest_file"

echo "===================================="
