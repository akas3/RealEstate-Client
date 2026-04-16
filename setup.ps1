$ErrorActionPreference = "Stop"

function Test-Command($name) {
  return Get-Command $name -ErrorAction SilentlyContinue
}

function Refresh-ProcessPath {
  $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
  $userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
  $env:Path = "$machinePath;$userPath"
}

function Resolve-MavenCommand {
  $mvn = Get-Command mvn -ErrorAction SilentlyContinue
  if ($mvn) {
    return $mvn.Source
  }

  $patterns = @(
    "$env:ProgramFiles\Apache\maven\bin\mvn.cmd",
    "$env:ProgramFiles\Apache\maven-*\bin\mvn.cmd",
    "$env:ProgramFiles\Apache Maven\bin\mvn.cmd",
    "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Apache.Maven_*\apache-maven-*\bin\mvn.cmd",
    "$env:ChocolateyInstall\bin\mvn.cmd"
  )

  foreach ($pattern in $patterns) {
    $candidate = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue |
      Sort-Object LastWriteTime -Descending |
      Select-Object -First 1
    if ($candidate) {
      return $candidate.FullName
    }
  }

  return $null
}

function Install-WithWingetCandidates($ids) {
  if (-not (Test-Command winget)) {
    return $false
  }

  winget source update | Out-Null
  foreach ($id in $ids) {
    Write-Host "Trying winget package: $id"
    winget install -e --id $id --source winget --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -eq 0) {
      return $true
    }
  }

  return $false
}

function Ensure-Java {
  $java = Test-Command java
  if ($java) {
    $version = & java -version 2>&1 | Select-Object -First 1
    if ($version -match '"(17|18|19|20|21|22|23|24|25)') {
      Write-Host "Java 17+ found."
      return
    }
  }

  Write-Host "Java 17 not found. Installing..."
  if (-not (Install-WithWingetCandidates @("EclipseAdoptium.Temurin.17.JDK"))) {
    Write-Host "Unable to install Java 17 via winget. Please install Java 17 manually."
    exit 1
  }

  Refresh-ProcessPath
}

function Ensure-Maven {
  $mavenCmd = Resolve-MavenCommand
  if ($mavenCmd) {
    Write-Host "Maven found."
    return $mavenCmd
  }

  Write-Host "Maven not found. Installing..."
  $installed = Install-WithWingetCandidates @(
    "Apache.Maven",
    "Maven.Maven"
  )

  if (-not $installed) {
    Write-Host "Unable to install Maven via winget. Please install Maven manually."
    exit 1
  }

  Refresh-ProcessPath
  $mavenCmd = Resolve-MavenCommand
  if (-not $mavenCmd) {
    Write-Host "Maven was installed but not found in PATH for this session."
    Write-Host "Close and reopen PowerShell, then run setup.ps1 again."
    exit 1
  }

  return $mavenCmd
}

Ensure-Java
$mavenCmd = Ensure-Maven

Write-Host "Building project..."
& $mavenCmd -q -DskipTests package

Write-Host "Build complete. Run the app with:"
Write-Host "  java -jar target/realestate-0.0.1-SNAPSHOT.jar"
