# Install the apprentice-leads-master skill into a skills directory.
param(
    [string]$SkillsDir = (Join-Path $HOME '.zcode\skills'),
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceSkill = Join-Path $repoRoot 'SKILL.md'
$sourceRefs = Join-Path $repoRoot 'references'
if (-not (Test-Path -LiteralPath $sourceSkill)) { throw "SKILL.md not found next to scripts/: $sourceSkill" }
if (-not (Test-Path -LiteralPath $sourceRefs)) { throw "references/ not found next to scripts/: $sourceRefs" }

$dest = Join-Path $SkillsDir 'apprentice-leads-master'
if (Test-Path -LiteralPath $dest) {
    if ($Force) {
        Remove-Item -LiteralPath $dest -Recurse -Force
    } else {
        $backup = $dest + '.bak-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
        Move-Item -LiteralPath $dest -Destination $backup
        Write-Host "Existing skill moved to: $backup"
    }
}

New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -LiteralPath $sourceSkill -Destination (Join-Path $dest 'SKILL.md')
Copy-Item -LiteralPath $sourceRefs -Destination (Join-Path $dest 'references') -Recurse

Write-Host "Skill installed to: $dest"
Write-Host 'Open a NEW agent session (skills are loaded at session start), then trigger:'
Write-Host '  "let the teacher on the page lead me" / "apprentice leads master" /'
Write-Host '  "use agentlimb to operate the page and collaborate with the teacher there"'
