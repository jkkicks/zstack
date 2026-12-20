# Pull the skills repo and link every skill into each agent's user skills folder.
# Windows version of sync.sh. Safe to run any time; the scheduled task runs it every 15 minutes.
#
#   scripts\sync.ps1 [-NoPull] [-Quiet]
#
# Links (directory junctions, so no admin or Developer Mode is needed):
#   %USERPROFILE%\.claude\skills\<name>  -> <repo>\skills\<name>   (Claude Code)
#   %USERPROFILE%\.agents\skills\<name>  -> <repo>\skills\<name>   (Codex and other agents)
# Never touches a folder it did not create. Removes only its own links whose skill
# was deleted from the repo or excluded on this machine.
param([switch]$NoPull, [switch]$Quiet)
$ErrorActionPreference = 'Continue'

$Repo    = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Src     = Join-Path $Repo 'skills'
$Config  = Join-Path $HOME '.config\agent-skills'
$State   = Join-Path $HOME '.local\state\agent-skills'
$Log     = Join-Path $State 'sync.log'
$Targets = @((Join-Path $HOME '.claude\skills'), (Join-Path $HOME '.agents\skills'))

New-Item -ItemType Directory -Force $State, $Config | Out-Null
# Remember where the repo was last time, so links into an old clone location count as ours.
$repoFile = Join-Path $Config 'repo'
$PrevSrc = $null
if (Test-Path $repoFile) {
  $prev = (Get-Content $repoFile -TotalCount 1).Trim()
  if ($prev -and $prev -ine $Repo) { $PrevSrc = Join-Path $prev 'skills' }
}
[IO.File]::WriteAllText($repoFile, "$Repo`n")

function Write-Log([string]$msg) {
  $line = "{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
  [IO.File]::AppendAllText($Log, "$line`n")
  if (-not $Quiet) { Write-Host $msg }
}

# Run a git command in the repo; returns $true on success. Output goes to the log.
function Invoke-Git {
  $out = & git -C $Repo @args 2>&1
  if ($out) { [IO.File]::AppendAllText($Log, (($out | Out-String).TrimEnd() + "`n")) }
  return ($LASTEXITCODE -eq 0)
}
function Get-GitCount([string]$range) { [int](& git -C $Repo rev-list --count $range 2>$null) }

# One run at a time.
$lockPath = Join-Path $State 'sync.lock'
try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') } catch { exit 0 }

try {
  # ---- pull (and push commits made on this machine) ---------------------------
  & git -C $Repo rev-parse --abbrev-ref '@{u}' *> $null
  if (-not $NoPull -and $LASTEXITCODE -eq 0) {
    $env:GIT_TERMINAL_PROMPT = '0'
    if (Invoke-Git fetch --quiet) {
      $behind = Get-GitCount 'HEAD..@{u}'
      $ahead  = Get-GitCount '@{u}..HEAD'
      if ($behind -gt 0 -and $ahead -eq 0) {
        if (Invoke-Git merge --ff-only --quiet '@{u}') { Write-Log "pulled $behind commit(s)" }
        else { Write-Log "WARN: could not fast-forward (local edits conflict with incoming changes)" }
      } elseif ($behind -gt 0) {
        if (Invoke-Git rebase --autostash --quiet '@{u}') { Write-Log "rebased $ahead local commit(s) onto $behind incoming" }
        else { Invoke-Git rebase --abort | Out-Null; Write-Log "WARN: local and remote commits conflict; resolve by hand in $Repo" }
      }
      $ahead  = Get-GitCount '@{u}..HEAD'
      $behind = Get-GitCount 'HEAD..@{u}'
      if ($ahead -gt 0 -and $behind -eq 0) {
        if (Invoke-Git push --quiet) { Write-Log "pushed $ahead commit(s)" } else { Write-Log "WARN: push failed" }
      }
    } else { Write-Log "WARN: fetch failed (offline?)" }
  }

  # ---- link -------------------------------------------------------------------
  $excluded = @()
  $excludeFile = Join-Path $Config 'exclude'
  if (Test-Path $excludeFile) {
    $excluded = Get-Content $excludeFile | ForEach-Object { ($_ -replace '#.*', '').Trim() } | Where-Object { $_ }
  }

  function Get-LinkTarget($item) {
    if ($item.LinkType -in 'Junction', 'SymbolicLink') { return [string]@($item.Target)[0] }
    return $null
  }

  foreach ($target in $Targets) {
    New-Item -ItemType Directory -Force $target | Out-Null

    # Remove our links whose skill is gone, excluded here, or in the repo's old location.
    foreach ($item in Get-ChildItem -LiteralPath $target -Force -Directory -ErrorAction SilentlyContinue) {
      $dest = Get-LinkTarget $item
      if (-not $dest) { continue }
      $current = $dest.StartsWith("$Src\", [StringComparison]::OrdinalIgnoreCase)
      $old = $PrevSrc -and $dest.StartsWith("$PrevSrc\", [StringComparison]::OrdinalIgnoreCase)
      if (-not ($current -or $old)) { continue }
      if ($old -or -not (Test-Path (Join-Path $dest 'SKILL.md')) -or $excluded -contains $item.Name) {
        [IO.Directory]::Delete($item.FullName)  # removes the junction only, never its contents
        Write-Log "unlinked $($item.Name) from $target"
      }
    }

    foreach ($dir in Get-ChildItem -LiteralPath $Src -Directory) {
      if (-not (Test-Path (Join-Path $dir.FullName 'SKILL.md'))) { continue }
      if ($excluded -contains $dir.Name) { continue }
      $link = Join-Path $target $dir.Name
      $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
      if ($existing) {
        $dest = Get-LinkTarget $existing
        if ($dest -and $dest.TrimEnd('\') -ieq $dir.FullName) { continue }
        if ($dest -and -not (Test-Path -LiteralPath $dest)) {
          [IO.Directory]::Delete($existing.FullName)  # dangling link
        } else {
          Write-Log "WARN: $link already exists and is not ours; leaving it alone"
          continue
        }
      }
      New-Item -ItemType Junction -Path $link -Target $dir.FullName | Out-Null
      Write-Log "linked $($dir.Name) into $target"
    }
  }

  # Keep the log short.
  $lines = [IO.File]::ReadAllLines($Log)
  if ($lines.Count -gt 500) { [IO.File]::WriteAllLines($Log, $lines[-200..-1]) }
} finally {
  $lock.Close()
}
exit 0
