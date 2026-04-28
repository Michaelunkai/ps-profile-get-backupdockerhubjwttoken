$__extractedFunctionName = 'Get-BackupDockerHubJwtToken'
$__extractedCommandName = 'Get-BackupDockerHubJwtToken'
$__extractedScriptPath = $PSCommandPath
$__extractedArgs = @($args)
if ($__extractedArgs -contains '-SelfTest') {
    [pscustomobject]@{
        Function = $__extractedFunctionName
        Command = $__extractedCommandName
        Script = $__extractedScriptPath
        Exists = [bool](Test-Path -LiteralPath $__extractedScriptPath)
        Mode = 'SelfTest'
    } | ConvertTo-Json -Compress
    return
}

function Get-BackupDockerHubJwtToken {
    Initialize-BackupDockerEnvironment

    if ($script:BackupDockerHubJwtToken -and $script:BackupDockerHubJwtTokenExpiresAt -and (Get-Date) -lt $script:BackupDockerHubJwtTokenExpiresAt) {
        return $script:BackupDockerHubJwtToken
    }

    $helper = Get-Command 'docker-credential-desktop' -ErrorAction SilentlyContinue
    if (-not $helper) {
        $helper = Get-Command 'docker-credential-wincred' -ErrorAction SilentlyContinue
    }
    if (-not $helper) {
        return $null
    }

    $server = 'https://index.docker.io/v1/'
    $rawCredentialOutput = @($server | & $helper.Source get 2>&1)
    $credentials = ConvertFrom-BackupDockerCredentialOutput -CredentialOutput $rawCredentialOutput
    if (-not $credentials.Username -or -not $credentials.Secret) {
        return $null
    }

    try {
        $body = @{
            username = $credentials.Username
            password = $credentials.Secret
        } | ConvertTo-Json
        $loginResponse = Invoke-RestMethod -Method Post -Uri "$script:BackupDockerHubBaseUri/v2/users/login/" -ContentType 'application/json' -Body $body
        if (-not $loginResponse.token) {
            return $null
        }

        $script:BackupDockerHubJwtToken = $loginResponse.token
        $script:BackupDockerHubJwtTokenExpiresAt = (Get-Date).AddMinutes(10)
        return $script:BackupDockerHubJwtToken
    } catch {
        return $null
    }
}

& $__extractedCommandName @__extractedArgs