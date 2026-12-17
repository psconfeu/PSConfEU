
function Get-PSConfEUSchedule {
    <#
    .SYNOPSIS
        Gets the PSConfEU 2027 schedule.

    .DESCRIPTION
        Returns normalized Sessionize sessions as pipeline objects by default. Filter
        sessions by title, speaker, room, date, or free-text search, or export the
        schedule as JSON, CSV, HTML, or Excel.

    .PARAMETER EventId
        Sessionize event identifier. Defaults to the PSConfEU 2027 event.

    .PARAMETER Title
        Wildcard filter applied to session titles.

    .PARAMETER Speaker
        Wildcard filter applied to speaker names.

    .PARAMETER Room
        Wildcard filter applied to room names.

    .PARAMETER Date
        Filter sessions to the specified event date.

    .PARAMETER Search
        Wildcard search across session title, speaker names, and room.

    .PARAMETER Output
        Return objects or raw Sessionize data, or write JSON, CSV, HTML, or Excel.

    .PARAMETER FileDirectory
        Directory to save an export. Defaults to the system temporary directory.

    .PARAMETER Show
        Open the exported file after it has been created.

    .PARAMETER CacheDurationMinutes
        How long to reuse Sessionize data. Set to zero or use NoCache to bypass cache.

    .EXAMPLE
        Get-PSConfEUSchedule

        Returns normalized sessions suitable for filtering, formatting, and pipelines.

    .EXAMPLE
        Get-PSConfEUSchedule -Speaker '*Smith*' | Sort-Object StartsAt | Format-Table Day, StartTime, Room, Title

        Finds sessions by speaker and displays them in chronological order.

    .EXAMPLE
        Get-PSConfEUSchedule -Date '2027-06-08' -Output Csv -FileDirectory ./agenda

        Exports the selected conference day to CSV.

    .EXAMPLE
        Get-PSConfEUSchedule -Output Excel -Show

        Exports the schedule to an Excel workbook when ImportExcel is installed.

    .NOTES
        Author: PSConfEU community
    #>
    [CmdletBinding()]
    param (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = '9d68ehft',

        [Parameter()]
        [string] $Title,

        [Parameter()]
        [string] $Speaker,

        [Parameter()]
        [string] $Room,

        [Parameter()]
        [string] $Date,

        [Parameter()]
        [Alias('Filter')]
        [string] $Search,

        [Parameter()]
        [ValidateSet('Object', 'Raw', 'Json', 'Csv', 'Html', 'Excel')]
        [string] $Output = 'Object',

        [Parameter()]
        [Alias('OutputDirectory')]
        [string] $FileDirectory = [System.IO.Path]::GetTempPath(),

        [Parameter()]
        [switch] $Show,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $data = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
    if ($Output -eq 'Raw') {
        return $data
    }

    $sessions = @(ConvertTo-PSConfEUSession -Data $data)
    if ($Title) {
        $sessions = @($sessions | Where-Object { $_.Title -like $Title })
    }
    if ($Speaker) {
        $sessions = @($sessions | Where-Object { $_.SpeakerNames -like $Speaker })
    }
    if ($Room) {
        $sessions = @($sessions | Where-Object { $_.Room -like $Room })
    }
    if ($Date) {
        $sessions = @($sessions | Where-Object { $_.Date -eq $Date })
    }
    if ($Search) {
        $sessions = @($sessions | Where-Object {
            $_.Title -like $Search -or $_.SpeakerNames -like $Search -or $_.Room -like $Search
        })
    }

    $sessions = @($sessions | Sort-Object StartsAt, Room, Title)
    if ($Output -eq 'Object') {
        return $sessions
    }
    if ($Output -eq 'Json') {
        return ($sessions | ConvertTo-Json -Depth 100)
    }

    if (-not (Test-Path -LiteralPath $FileDirectory -PathType Container)) {
        $null = New-Item -Path $FileDirectory -ItemType Directory -Force -ErrorAction Stop
    }
    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $extension = switch ($Output) {
        'Csv' { 'csv' }
        'Html' { 'html' }
        'Excel' { 'xlsx' }
        default { throw "Unsupported output format '$Output'." }
    }
    $filePath = Join-Path -Path $FileDirectory -ChildPath "PSConfEU-Schedule-$timestamp.$extension"

    switch ($Output) {
        'Csv' {
            $sessions | Export-Csv -LiteralPath $filePath -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
        }
        'Html' {
            $sessions | ConvertTo-Html -Title 'PSConfEU 2027 Schedule' |
                Set-Content -LiteralPath $filePath -Encoding UTF8 -ErrorAction Stop
        }
        'Excel' {
            if (-not (Get-Module -ListAvailable -Name ImportExcel)) {
                throw 'Excel export requires the optional ImportExcel module. Install it with: Install-Module ImportExcel'
            }
            Import-Module ImportExcel -ErrorAction Stop
            $sessions | Export-Excel -Path $filePath -WorksheetName 'Schedule' -AutoSize -FreezeTopRow -BoldTopRow -ErrorAction Stop
        }
    }

    if ($Show) {
        Invoke-Item -LiteralPath $filePath -ErrorAction Stop
    }
    Get-Item -LiteralPath $filePath
}