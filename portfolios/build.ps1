# Generates inline JavaScript from .md files in this folder
# Run: powershell -File build.ps1

param(
  [string]$Manifest = "manifest.json",
  [string]$OutputIndex = "../index.html",
  [string]$OutputDetail = "../detail.html"
)

$ids = Get-Content $Manifest | ConvertFrom-Json

# Build project data for index.html (no body)
$jsIndex = "[\n"
$jsDetail = "{\n"
foreach ($id in $ids) {
  $md = Get-Content ".\$id.md" -Raw
  # Parse frontmatter
  if ($md -match '^---\s*\n([\s\S]*?)\n---') {
    $fm = $matches[1]
    $bodyStart = $md.IndexOf('---', $md.IndexOf('---') + 3) + 3
    $body = $md.Substring($bodyStart).Trim()
    # Convert body to JSON-safe string
    $bodyJson = $body.Replace('\', '\\').Replace('"', '\"').Replace("`n", '\n').Replace("`r", '')

    # Parse frontmatter fields
    $title = ""
    $thumbnail = ""
    $alt = ""
    $desc = ""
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

    if ($id -ne $ids[0]) { $jsIndex += ","; $jsDetail += "," }
    $jsIndex += "{id:'$id',title:'$safeTitle',thumbnail:'$safeThumb',alt:'$safeAlt'" + ($desc ? ",'description':'$safeDesc'" : "") + "}"
    $jsDetail += "$id:{title:'$safeTitle',thumbnail:'$safeThumb',alt:'$safeAlt'" + ($desc ? ",'description':'$safeDesc'" : "") + ",body:'$bodyJson'}"
  }
}
$jsIndex += "]"
$jsDetail += "}"

# Output for index.html
Write-Host "=== INDEX.JS DATA (replace var projects=... ) ==="
Write-Host "var projects=$jsIndex"
Write-Host ""
Write-Host "=== DETAIL.JS DATA (replace var projectsData={...} ) ==="
Write-Host "var projectsData=$jsDetail"
