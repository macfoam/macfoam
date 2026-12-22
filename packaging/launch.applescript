set launcher to POSIX path of (path to me) & "Contents/Resources/openfoam"
tell application "Terminal"
    do script quoted form of launcher
    activate
end tell
