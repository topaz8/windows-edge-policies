function Check-IfAdmin {
    net session *>$null

    if ($LASTEXITCODE -ne 0) {
        Write-Host "This script must be run as Administrator."
        exit 1
    }
}

function Check-FilesExist {
    $items = @(
        ".\edge-policies.reg",
        ".\reconfigs\enable_bookmarks.reg",
        ".\reconfigs\enable_devtools.reg",
        ".\reconfigs\enable_mssync.reg",
        ".\reconfigs\enable_webgl.reg",
        ".\reconfigs\enable_webusb.reg",
        ".\reconfigs\persist_cookies.reg",
        ".\reconfigs\persist_customsearchprovider_google.reg",
        ".\reconfigs\persist_customsearchprovider_ddg.reg",
        ".\reconfigs\persist_customsearchprovider_brave.reg",
        ".\reconfigs\unset_autodownloads.reg"
    )

    $missing = @()

    # insert any missing items into $missing
    # and we'll inform the user of them
    foreach ($item in $items) {
        if (-not (Test-Path -Path $item)) {
            $missing += $item
        }
    }

    if ($missing.Count -gt 0) {
        $list = ($missing | ForEach-Object { " $_ " }) -join "`n`t"
        Write-Host "Some important files are missing:`n`t$list"
        Write-Host "`nExiting."
        exit 1
    }
}

function Backup-EdgeHive {
    $edgeKey = "HKLM\SOFTWARE\Policies\Microsoft\Edge"
    $backupFileName = "edge_backup_$(Get-Date -Format "yyyyMMdd-HHmmss").reg"

    # i would use the desktop via ${env:USERPROFILE}\Desktop,
    # but if a system uses administrator protection, it would be inaccessible.
    # so until i figure out how to reliably save to the running user's Desktop,
    # lets just use ProgramData\RegistryBackups
    if (-not (Test-Path -Path ${env:ProgramData}\RegistryBackups)) {
        try {
            New-Item -Path ${env:ProgramData} -Name "RegistryBackups" -ItemType Directory -ErrorAction Stop | Out-Null
        }
        catch {
            Write-Host "Failed to create backup directory: $_"
            exit 1
        }
    }

    $outFile = "${env:ProgramData}\RegistryBackups\$backupFileName"

    # Test-Path is picky about registry paths, this inserts a : after HKLM
    # and reg export is picky that : should not be there
    if (Test-Path -Path ($edgeKey.Insert(4, ':'))) {
        $regOutput = reg export "$edgeKey" "$outFile" /y 2>&1
        $regExitCode = $LASTEXITCODE

        if ($regExitCode -ne 0) {
            Write-Host "reg.exe export failed, exit code: $regExitCode"
            Write-Host "$regOutput"
            exit 1
        }
    }

    Write-Host "Backed up Edge registry hive to: $outFile"
}

function Apply-BasePolicies {
    $regOutput = reg import ".\edge-policies.reg" 2>&1
    $regExitCode = $LASTEXITCODE

    if ($regExitCode -ne 0) {
        Write-Host "reg.exe import failed, exit code: $regExitCode"
        Write-Host "$regOutput"
        exit 1
    }

    Write-Host "Applied base Edge policies"
}

function Apply-PolicyReconfigurations {
    # bookmarks
    do {
        $answer = Read-Host "Enable bookmarks? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\enable_bookmarks.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # dev tools
    do {
        $answer = Read-Host "Enable Developer Tools? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\enable_devtools.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # webgl
    do {
        $answer = Read-Host "Enable WebGL? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\enable_webgl.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # mssync
    do {
        $answer = Read-Host "Enable Microsoft Sync services? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\enable_mssync.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # webusb
    do {
        $answer = Read-Host "Enable WebUSB? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\enable_webusb.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # cookies
    do {
        $answer = Read-Host "Enable persistent cookies? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\persist_cookies.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # auto downloads
    do {
        $answer = Read-Host "Reset Automatic Downloads to default behavior? [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            reg import ".\reconfigs\unset_autodownloads.reg" *>$null
            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")

    # search provider
    do {
        $answer = Read-Host "Do you want a custom search provider? Your choice will persist between Edge updates. [y|n]"
        if ($answer -eq 'y' -or $answer -eq 'Y') {
            Write-Host "Please make a selection:"
            Write-Host "`t(1) Google"
            Write-Host "`t(2) DuckDuckGo"
            Write-Host "`t(3) Brave"

            $answerIsValid = $false
            do {
                $answer = (Read-Host "Selection").Trim()
                switch ($answer) {
                    "1" {
                        reg import ".\reconfigs\persist_customsearchprovider_google.reg" *>$null
                        $answerIsValid = $true
                    }
                    "2" {
                        reg import ".\reconfigs\persist_customsearchprovider_ddg.reg" *>$null
                        $answerIsValid = $true
                    }
                    "3" {
                        reg import ".\reconfigs\persist_customsearchprovider_brave.reg" *>$null
                        $answerIsValid = $true
                    }
                    default {
                        Write-Host "Invalid answer."
                    }
                }
            } until ($answerIsValid)

            break
        }
        elseif ($answer -eq 'n' -or $answer -eq 'N') {
            break
        }
        else {
            Write-Host "Invalid answer: $answer"
        }
    } while ($answer -notmatch "^[YyNn]$")
}

Check-IfAdmin
Backup-EdgeHive
Check-FilesExist
Apply-BasePolicies
Apply-PolicyReconfigurations
