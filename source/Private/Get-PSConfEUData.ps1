# Module state. ModuleBuilder merges the Private folder ahead of the Public folder,
# so these are initialised before any command can run.
$script:PSConfEUDefaultEventId = '9d68ehft' # PSConfEU 2027
$script:PSConfEUCache = @{}

# The announced days of each event, used until Sessionize has a schedule to read them from.
$script:PSConfEUEventDates = @{
    '9d68ehft' = @{ Start = [datetime]::new(2027, 6, 21); End = [datetime]::new(2027, 6, 24) }
}
# The first day of the event after the default one. Set it when it has been announced.
$script:PSConfEUNextEventStart = $null

function Get-PSConfEUData {
    <#
    .SYNOPSIS
        Gets the Sessionize "All" view for an event, using the in-memory cache when it is fresh.

    .DESCRIPTION
        Returns the cache entry for the event: a hashtable with the response in Data and the
        time it was requested in RetrievedAt. The public commands add the objects they build
        from Data to the same entry, so the conversion is done once for each request to
        Sessionize and not once for each command.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $EventId,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $now = [datetime]::UtcNow
    $cached = $script:PSConfEUCache[$EventId]
    if (-not $NoCache -and $null -ne $cached -and $cached.RetrievedAt.AddMinutes($CacheDurationMinutes) -gt $now) {
        Write-Verbose "Using Sessionize data for event '$EventId' cached at $($cached.RetrievedAt.ToString('u'))."
        return $cached
    }

    if ($PSVersionTable.PSEdition -ne 'Core') {
        # Windows PowerShell can default to protocols that Sessionize no longer accepts.
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
    }

    # One request returns sessions, speakers, rooms, categories and questions.
    $uri = 'https://sessionize.com/api/v2/{0}/view/All' -f [uri]::EscapeDataString($EventId)
    Write-Verbose "Requesting $uri"
    try {
        $data = Invoke-RestMethod -Uri $uri -Method Get -TimeoutSec 30 -ErrorAction Stop
    }
    catch {
        $statusCode = [int] $_.Exception.Response.StatusCode
        if ($statusCode -eq 404) {
            $message = "Sessionize has no event with the ID '$EventId', or its API endpoint is not enabled."
            $category = [System.Management.Automation.ErrorCategory]::ObjectNotFound
        }
        else {
            $message = "Could not retrieve event '$EventId' from Sessionize: $($_.Exception.Message)"
            $category = [System.Management.Automation.ErrorCategory]::ConnectionError
        }
        $exception = [System.InvalidOperationException]::new($message, $_.Exception)
        $PSCmdlet.ThrowTerminatingError(
            [System.Management.Automation.ErrorRecord]::new($exception, 'PSConfEU.SessionizeRequestFailed', $category, $EventId)
        )
    }

    if ($null -eq $data -or $data -is [string] -or $null -eq $data.PSObject.Properties['sessions']) {
        $exception = [System.InvalidOperationException]::new("Sessionize did not return event data for '$EventId'.")
        $PSCmdlet.ThrowTerminatingError(
            [System.Management.Automation.ErrorRecord]::new(
                $exception, 'PSConfEU.SessionizeInvalidResponse', [System.Management.Automation.ErrorCategory]::InvalidData, $EventId
            )
        )
    }

    $entry = @{
        Data        = $data
        RetrievedAt = $now
    }
    $script:PSConfEUCache[$EventId] = $entry
    return $entry
}
