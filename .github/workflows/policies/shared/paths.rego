package paths

# Allowed file extensions for AI modification
allowed_extensions := {".ts", ".tsx", ".css", ".html", ".json"}

# Allowed directories for AI modification
allowed_directories := {"components/", "services/", "data/", "scripts/", "src/"}

# Test file patterns (always allowed)
testing_patterns := {"test.ts", "test.tsx", "spec.ts", "spec.tsx"}

# Explicitly denied paths
denied_paths := {".github/", "node_modules/", "policies/", "dist/"}

# Denied file patterns
denied_files := {".env", ".env.local", ".env.production", "package-lock.json"}

# Check if a file path is allowed
file_allowed(path) if {
    # Check it's not in denied paths
    not startswith_any(path, denied_paths)

    # Check it's not a denied file
    not endswith_any(path, denied_files)

    # Allow if it's a test file
    is_test_file(path)
}

file_allowed(path) if {
    # Check it's not in denied paths
    not startswith_any(path, denied_paths)

    # Check it's not a denied file
    not endswith_any(path, denied_files)

    # Allow if in allowed directory with allowed extension
    startswith_any(path, allowed_directories)
    endswith_any(path, allowed_extensions)
}

# Root-level allowed files
file_allowed(path) if {
    not contains(path, "/")
    endswith_any(path, {".ts", ".tsx", ".css", ".html"})
    not endswith_any(path, denied_files)
}

# Helper: check if string starts with any prefix in set
startswith_any(str, prefixes) if {
    prefix := prefixes[_]
    startswith(str, prefix)
}

# Helper: check if string ends with any suffix in set
endswith_any(str, suffixes) if {
    suffix := suffixes[_]
    endswith(str, suffix)
}

# Helper: check if file is a test file
is_test_file(path) if {
    pattern := testing_patterns[_]
    endswith(path, pattern)
}

# Validate all changed files
all_files_allowed(files) if {
    count([f | f := files[_]; not file_allowed(f)]) == 0
}

# Get list of disallowed files
disallowed_files(files) := result if {
    result := [f | f := files[_]; not file_allowed(f)]
}
