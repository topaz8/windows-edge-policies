function Check-IfAdmin {
    net session *>$null

    if ($LASTEXITCODE -ne 0) {
        Write-Host "This script must be run as Administrator."
        exit 1
    }
}

function Check-IfUserProfileValid {
    param(
        [Parameter(Mandatory)]
        [string]$UserProfile
    )

    if (-not (Test-Path -Path $UserProfile)) {
        return $false
    }
    else {
        return $true
    }
}

function Offer-UserList {
    Write-Host "Please choose your login user"

    $userList = @(Get-LocalUser | Select-Object -ExpandProperty Name)

    $n = 1
    $userList | ForEach-Object {
        Write-Host "$n : $_"
        $n++
    }

    $userChoiceIsValid = $false
    do {
        $choice = (Read-Host "Selection").Trim()

        if ([int]$choice -gt ($n-1) -or [int]$choice -lt 1) {
            Write-Host "Your choice is invalid. Please try again."
        }
        else {
            $userChoiceIsValid = $true
        }
    } while (-not $userChoiceIsValid)

    return $userList[($choice-1)]
}

function Set-GlobalFileSavePaths {
    # try to get running user's profile, we strip 'ADMIN_' and '.COMPUTERNAME$' if \
    # the system is using Admin Protection. if not, the -replaces doesn't matter
    # if the path we got is invalid, e.g. if the running user's username is too long \
    # and Admin Protection truncated it, then we present a list of users on the \
    # system to choose from. we then try to save to the chosen user's desktop. if for \
    # some reason that user's profile path is invalid, we will fallback to ProgramData.

    $runningUserProfile = ${env:USERPROFILE} -replace "ADMIN_" -replace "\..*"

    if (Check-IfUserProfileValid -UserProfile "$runningUserProfile") {
        $global:fileSavePath = "$runningUserProfile\Desktop"
    }
    else {
        $selectedUser = Offer-UserList
        # we have to use Resolve-Path because otherwise this prints the path literally later,
        # so including the \..\ which works but may be confusing to the user
        $selectedUserProfile = (Resolve-Path "${env:USERPROFILE}\..\$selectedUser").Path

        if (Check-IfUserProfileValid -UserProfile "$selectedUserProfile") {
            $global:fileSavePath = "$selectedUserProfile\Desktop"
        }
        else {
            if (-not (Test-Path -Path ${env:ProgramData}\RegistryBackups)) {
                try {
                    New-Item -Path ${env:ProgramData} -Name "RegistryBackups" -ItemType Directory -ErrorAction Stop | Out-Null
                    $global:fileSavePath = "${env:ProgramData}\RegistryBackups"
                    $global:programDataUsed = $true
                    Write-Host "Failed to get a valid user path. Falling back to ${env:ProgramData}\RegistryBackups"
                }
                catch {
                    Write-Host "Failed to create backup directory: $_"
                    exit 1
                }
            }
        }
    }
}

function Check-FilesExist {
    $items = @(
        ".\edge-policies.reg",
        ".\reconfigs\enable_bookmarks.reg",
        ".\reconfigs\enable_devtools.reg",
        ".\reconfigs\enable_featureflags.reg",
        ".\reconfigs\enable_mssync.reg",
        ".\reconfigs\enable_screenshots.reg",
        ".\reconfigs\enable_sslerroverride.reg",
        ".\reconfigs\enable_webgl.reg",
        ".\reconfigs\enable_webusb.reg",
        ".\reconfigs\persist_cookies.reg",
        ".\reconfigs\persist_customsearchprovider_brave.reg",
        ".\reconfigs\persist_customsearchprovider_ddg.reg",
        ".\reconfigs\persist_customsearchprovider_google.reg",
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

    # Test-Path is picky about registry paths, this inserts a : after HKLM
    # and reg export is picky that : should not be there
    if (Test-Path -Path ($edgeKey.Insert(4, ':'))) {
        $regOutput = reg export "$edgeKey" "$fileSavePath\$backupFileName" /y 2>&1
        $regExitCode = $LASTEXITCODE

        if ($regExitCode -ne 0) {
            Write-Host "reg.exe export failed, exit code: $regExitCode"
            Write-Host "$regOutput"
            exit 1
        }
    }

    Write-Host "Backed up Edge registry hive to: $fileSavePath\$backupFileName"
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
    function Ask-Question {
        param(
            [Parameter(Mandatory)]
            [string]$Question,

            [Parameter(Mandatory)]
            [string]$ReconfigFile
        )

        do {
            $answer = (Read-Host "$Question").Trim()
            if ($answer -eq 'y' -or $answer -eq 'Y') {
                reg import "$ReconfigFile" *>$null
                Write-ConfigFromAnswers -ChosenReconfigFile "$ReconfigFile"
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

    # todo: try to better this or try to incorporate into Ask-Question
    function Ask-SearchProviderQuestion {
        param(
            [Parameter(Mandatory)]
            [string]$Question
        )

        $searchProviders = @(
            ".\reconfigs\persist_customsearchprovider_google.reg",
            ".\reconfigs\persist_customsearchprovider_ddg.reg",
            ".\reconfigs\persist_customsearchprovider_brave.reg"
        )

        do {
            $answer = Read-Host "$Question"
            if ($answer -eq 'y' -or $answer -eq 'Y') {
                Write-Host "Please make a selection:"
                Write-Host "`t(1) Google"
                Write-Host "`t(2) DuckDuckGo"
                Write-Host "`t(3) Brave"

                $answerIsValid = $false
                do {
                    $answer = (Read-Host "Selection").Trim()
                    switch ($answer) {
                        "1" { # google
                            reg import $searchProviders[0] *>$null
                            $ReconfigFile = $searchProviders[0]
                            $answerIsValid = $true
                        }
                        "2" { # ddg
                            reg import $searchProviders[1] *>$null
                            $ReconfigFile = $searchProviders[1]
                            $answerIsValid = $true
                        }
                        "3" { # brave
                            reg import $searchProviders[2] *>$null
                            $ReconfigFile = $searchProviders[2]
                            $answerIsValid = $true
                        }
                        default {
                            Write-Host "Invalid answer."
                        }
                    }
                } until ($answerIsValid)

                Write-ConfigFromAnswers -ChosenReconfigFile "$ReconfigFile"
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

    function Write-ConfigFromAnswers {
        param(
            [Parameter(Mandatory)]
            [string]$ChosenReconfigFile
        )

        $regFileHeader = @(
            'Windows Registry Editor Version 5.00',
            '',
            '[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Edge]'
        )

        $customConfigFile = "$fileSavePath\custom_edge_policies.reg"

        # rewrite custom config file every script run, starting when the user chooses
        # yes to any question
        # if you have an existing config please move it
        # also if the user chooses yes to anything, the first
        # yes will notify the user a config file is being saved for them and where
        if (-not $script:customConfigFileInitialized) {
            Write-Host "Note: custom config being saved at $customConfigFile"
            Set-Content -Path "$customConfigFile" -Value $regFileHeader
            $script:customConfigFileInitialized = $true
        }

        (Select-String -Path "$ChosenReconfigFile" -Pattern '^"').Line |
            Add-Content -Path $customConfigFile
    }

    # bookmarks
    Ask-Question -Question "Enable bookmarks? [y|n]" -ReconfigFile ".\reconfigs\enable_bookmarks.reg"

    # dev tools
    Ask-Question -Question "Enable Developer Tools? [y|n]" -ReconfigFile ".\reconfigs\enable_devtools.reg"

    # webgl
    Ask-Question -Question "Enable WebGL? [y|n]" -ReconfigFile ".\reconfigs\enable_webgl.reg"

    # mssync
    Ask-Question -Question "Enable Microsoft Sync services? [y|n]" -ReconfigFile ".\reconfigs\enable_mssync.reg"

    # webusb
    Ask-Question -Question "Enable WebUSB? [y|n]" -ReconfigFile ".\reconfigs\enable_webusb.reg"

    # cookies
    Ask-Question -Question "Enable persistent cookies? [y|n]" -ReconfigFile ".\reconfigs\persist_cookies.reg"

    # auto downloads
    Ask-Question -Question "Reset Automatic Downloads to default behavior? [y|n]" -ReconfigFile ".\reconfigs\unset_autodownloads.reg"

    # ssl override
    Ask-Question -Question "By default, continuing from TLS errors is disallowed. Do you want to change this behavior? Use e.g. if you use self signed certs not trusted by your OS, otherwise say n. [y|n]" `
        -ReconfigFile ".\reconfigs\enable_sslerroverride.reg"

    # screenshots
    Ask-Question -Question "Enable screenshots? [y|n]" -ReconfigFile ".\reconfigs\enable_screenshots.reg"

    # feature flags
    Ask-Question -Question "Enable feature flags? [y|n]" -ReconfigFile ".\reconfigs\enable_featureflags.reg"

    # search provider
    Ask-SearchProviderQuestion -Question "Do you want a custom search provider? Your choice will persist between Edge updates. [y|n]"
}

Check-IfAdmin
Set-GlobalFileSavePaths
Backup-EdgeHive
Check-FilesExist
Apply-BasePolicies
Apply-PolicyReconfigurations

if ($programDataUsed) {
    Write-Host "Please move files in $fileSavePath to your user's storage."
}

Remove-Variable fileSavePath, programDataUsed -Scope Global -ErrorAction SilentlyContinue