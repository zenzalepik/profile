# Generates inline JavaScript from .md files in this folder
# Run: powershell -File build.ps1

param(
  [string]$Manifest = "manifest.json",
  [string]$OutputIndex = "../index.html",
  [string]$OutputDetail = "../detail.html"
)

$ids = Get-Content $Manifest | ConvertFrom-Json

# Build project data arrays
$idxEntries = @(); $detEntries = @()
foreach ($id in $ids) {
  $md = Get-Content ".\$id.md" -Raw
  if ($md -match '^---\s*\n([\s\S]*?)\n---') {
    $fm = $matches[1]
    $bodyStart = $md.IndexOf('---', $md.IndexOf('---') + 3) + 3
    $body = $md.Substring($bodyStart).Trim()
    $bodyJson = $body.Replace('\', '\\').Replace("'", "\'").Replace("`n", '\n').Replace("`r", '')

    $title = ""; $thumbnail = ""; $alt = ""; $desc = ""
    foreach ($line in $fm -split "`n") {
      if ($line -match '^(\w+):\s*(.+)$') {
        $val = $matches[2].Trim().Trim('"').Trim("'")
        switch ($matches[1]) {
          'title' { $title = $val }
          'thumbnail' { $thumbnail = $val }
          'alt' { $alt = $val }
          'description' { $desc = $val }
        }
      }
    }

    $safeTitle = $title.Replace('\', '\\').Replace("'", "\'")
    $safeThumb = $thumbnail.Replace('\', '\\').Replace("'", "\'")
    $safeAlt = $alt.Replace('\', '\\').Replace("'", "\'")
    $safeDesc = $desc.Replace('\', '\\').Replace("'", "\'")

    $descPart = if ($desc) { ",'description':'$safeDesc'" } else { "" }
    $common = "title:'$safeTitle',thumbnail:'$safeThumb',alt:'$safeAlt'$descPart"
    # Quote key if it contains hyphens (not a valid JS identifier)
    $key = if ($id -match '-') { "'$id'" } else { $id }
    $idxEntries += "{id:'$id',$common}"
    $detEntries += "${key}:{$common,body:'$bodyJson'}"
  }
}

$jsIdx = "var projects=[" + ($idxEntries -join ",") + "]"
$jsDet = "var projectsData={" + ($detEntries -join ",") + "}"

# Helper: find matching close brace starting from position $start (which is at '{')
function FindMatchingBrace($text, $start) {
  $depth = 0; $i = $start
  while ($i -lt $text.Length) {
    $c = $text[$i]
    if ($c -eq '{') { $depth++ }
    elseif ($c -eq '}') { $depth--; if ($depth -eq 0) { return $i } }
    $i++
  }
  return -1
}

# Write to index.html (simple array, no nested braces)
$idxContent = Get-Content $OutputIndex -Raw
$idxContent = $idxContent -replace '(?s)var projects=\[.*?\]', $jsIdx
Set-Content -Path $OutputIndex -Value $idxContent -NoNewline

# Write to detail.html (use brace counting for nested objects)
$detContent = Get-Content $OutputDetail -Raw
$marker = 'projectsData='
$pos = $detContent.IndexOf($marker)
  if ($pos -ge 0) {
  $start = $pos + $marker.Length  # position of opening '{'
  $end = FindMatchingBrace $detContent $start
  if ($end -ge 0) {
    $before = $detContent.Substring(0, $pos)
    $after = $detContent.Substring($end + 1)
    # Insert the new projectsData (strips 'var projectsData=' prefix from $jsDet)
    $detRepl = $jsDet.Substring($jsDet.IndexOf('=')+1)
    $detContent = $before + 'projectsData=' + $detRepl + $after
    Set-Content -Path $OutputDetail -Value $detContent -NoNewline
  }
}

Write-Host "Updated $OutputIndex and $OutputDetail from $($ids.Count) markdown files"
