$ErrorActionPreference = "Stop"
$StudioPy = Join-Path $PSScriptRoot "studio.py"
Start-Process "http://127.0.0.1:8765"
python $StudioPy --port 8765
