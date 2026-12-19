function Get-PSConfEUSchedule {
    <#
    .SYNOPSIS
        Gets the PSConfEU schedule, or exports it to a file.

    .DESCRIPTION
        Gets the sessions that have a time on the PSConfEU schedule, in running order. By
        default they are returned as objects. They can also be returned as JSON, or saved as
        a CSV, HTML or Excel file.

        Sessions without a time are not part of the schedule. Use Get-PSConfEUSession to see
        every session, including those.

    .PARAMETER Title
        Gets sessions with this title. Wildcards are supported.

    .PARAMETER Speaker
        Gets sessions presented by these speakers. Wildcards are supported.

    .PARAMETER Room
        Gets sessions in this room. Wildcards are supported.

    .PARAMETER Date
        Gets sessions that start on this day.

    .PARAMETER Search
        Gets sessions with this text anywhere in the title, description, speakers, room or
        categories. If you use wildcards the whole value has to match the pattern.

    .PARAMETER Output
        What to return. Object returns session objects and is the default. Raw returns the
        data exactly as Sessionize sent it, without filtering. Json returns a JSON string.
        Csv, Html and Excel save a file and return it. Excel needs the ImportExcel module.

    .PARAMETER FileDirectory
        The directory to save a CSV, HTML or Excel file in. It is created if it does not
        exist. Defaults to the temporary directory of the current user.

    .PARAMETER Show
        Opens the CSV, HTML or Excel file once it has been saved.

    .PARAMETER EventId
        The Sessionize event ID. Defaults to PSConfEU 2027.

    .PARAMETER CacheDurationMinutes
        How long data from Sessionize is reused before it is requested again. Defaults to 5.

    .PARAMETER NoCache
        Requests fresh data from Sessionize now, and replaces what is in the cache.

    .EXAMPLE
        Get-PSConfEUSchedule

        Gets the whole schedule in running order.

    .EXAMPLE
        Get-PSConfEUSchedule -Speaker '*Smith*' | Format-Table Day, StartTime, Room, Title

        Shows when and where every speaker whose name contains Smith is presenting.

    .EXAMPLE
        Get-PSConfEUSchedule -Date 2027-06-08 -Output Csv -FileDirectory ./agenda

        Saves the schedule of one day as a CSV file in the agenda directory.

    .EXAMPLE
        Get-PSConfEUSchedule -Output Excel -Show

        Saves the schedule as an Excel workbook and opens it.

    .OUTPUTS
        PSConfEU.Session
        System.String
        System.IO.FileInfo
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseOutputTypeCorrectly', '', Justification = 'The array holds PSConfEU.Session objects, which is declared. The rule cannot see custom type names.')]
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType('PSConfEU.Session', [string], [System.IO.FileInfo])]
    param (
        [Parameter()]
        [SupportsWildcards()]
        [string] $Title,

        [Parameter()]
        [SupportsWildcards()]
        [string[]] $Speaker,

        [Parameter()]
        [SupportsWildcards()]
        [string] $Room,

        [Parameter()]
        [datetime] $Date,

        [Parameter()]
        [Alias('Filter')]
        [SupportsWildcards()]
        [string] $Search,

        [Parameter()]
        [ValidateSet('Object', 'Raw', 'Json', 'Csv', 'Html', 'Excel')]
        [string] $Output = 'Object',

        [Parameter()]
        [Alias('OutputDirectory')]
        [ValidateNotNullOrEmpty()]
        [string] $FileDirectory = [System.IO.Path]::GetTempPath(),

        [Parameter()]
        [switch] $Show,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = $script:PSConfEUDefaultEventId,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    if ($Output -eq 'Raw') {
        return (Get-PSConfEUData -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache).Data
    }

    if ($Output -eq 'Excel' -and -not (Get-Command -Name Export-Excel -ErrorAction Ignore)) {
        $exception = [System.Management.Automation.CommandNotFoundException]::new(
            'Excel output needs the ImportExcel module. Install it with: Install-Module ImportExcel'
        )
        $PSCmdlet.ThrowTerminatingError(
            [System.Management.Automation.ErrorRecord]::new(
                $exception, 'PSConfEU.ImportExcelMissing', [System.Management.Automation.ErrorCategory]::NotInstalled, 'ImportExcel'
            )
        )
    }

    $sessionParameters = @{}
    foreach ($name in 'Title', 'Speaker', 'Room', 'Date', 'Search', 'EventId', 'CacheDurationMinutes', 'NoCache') {
        if ($PSBoundParameters.ContainsKey($name)) {
            $sessionParameters[$name] = $PSBoundParameters[$name]
        }
    }
    $matching = @(Get-PSConfEUSession @sessionParameters)
    $sessions = @($matching | Where-Object { $null -ne $_.StartsAt })

    if ($matching.Count -gt 0 -and $sessions.Count -eq 0) {
        Write-Warning ("None of the $($matching.Count) matching sessions has a time yet, so the schedule is empty. " +
            'Use Get-PSConfEUSession to see sessions that have not been scheduled.')
    }

    if ($Output -eq 'Object') {
        # Time-aware easter eggs, on the information stream. Only for objects: a file or
        # JSON is usually made by a script.
        $entry = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes 1440
        $scheduleMessageParameters = @{
            Session    = $sessions
            EventDate  = Get-PSConfEUEventDate -Data $entry.Data -EventId $EventId
            Unfiltered = -not ($PSBoundParameters.Keys | Where-Object { $_ -in 'Title', 'Speaker', 'Room', 'Date', 'Search' })
        }
        $informationAction = Get-PSConfEUInformationAction -BoundParameters $PSBoundParameters -Preference $InformationPreference
        foreach ($message in Get-PSConfEUScheduleMessage @scheduleMessageParameters) {
            Write-Information -MessageData $message -InformationAction $informationAction
        }

        $sessions
        return
    }
    if ($Output -eq 'Json') {
        # -InputObject keeps the result a JSON array when there is only one session.
        return ConvertTo-Json -InputObject @($sessions | ConvertTo-PSConfEUExportRow -KeepArrays) -Depth 5
    }

    $rows = @($sessions | ConvertTo-PSConfEUExportRow)
    if (-not (Test-Path -LiteralPath $FileDirectory -PathType Container)) {
        $null = New-Item -Path $FileDirectory -ItemType Directory -Force -ErrorAction Stop
    }
    $extension = @{ Csv = 'csv'; Html = 'html'; Excel = 'xlsx' }[$Output]
    $fileName = 'PSConfEU-Schedule-{0:yyyyMMdd-HHmmss}.{1}' -f (Get-Date), $extension
    $filePath = Join-Path -Path (Convert-Path -LiteralPath $FileDirectory) -ChildPath $fileName

    switch ($Output) {
        'Csv' {
            $csvParameters = @{
                LiteralPath = $filePath
                Encoding    = 'UTF8'
                ErrorAction = 'Stop'
            }
            if ($PSVersionTable.PSVersion.Major -lt 6) {
                # Only Windows PowerShell writes the type header by default.
                $csvParameters['NoTypeInformation'] = $true
            }
            $rows | Export-Csv @csvParameters
        }
        'Html' {
            $htmlParameters = @{
                Title    = 'PSConfEU Schedule'
                Property = 'Day', 'Date', 'StartTime', 'EndTime', 'Room', 'Title', 'SpeakerNames'
                Head     = '<meta charset="utf-8"><style>body{font-family:Segoe UI,Arial,sans-serif}table{border-collapse:collapse}th,td{border:1px solid #ccc;padding:4px 8px;text-align:left}th{background:#012456;color:#fff}</style>'
            }
            $rows | ConvertTo-Html @htmlParameters | Set-Content -LiteralPath $filePath -Encoding UTF8 -ErrorAction Stop
        }
        'Excel' {
            $excelParameters = @{
                Path          = $filePath
                WorksheetName = 'Schedule'
                TableName     = 'Schedule'
                AutoSize      = $true
                FreezeTopRow  = $true
                ErrorAction   = 'Stop'
            }
            $rows | Export-Excel @excelParameters
        }
    }

    if ($Show) {
        Invoke-Item -LiteralPath $filePath -ErrorAction Stop
    }
    Get-Item -LiteralPath $filePath
}
