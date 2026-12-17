function Get-PSConfEUSession {
    <#
    .SYNOPSIS
        Finds PSConfEU sessions.

    .DESCRIPTION
        Returns normalized PSConfEU 2027 sessions, with optional wildcard filters.
        Output objects can be piped directly to standard PowerShell commands.

    .PARAMETER Title
        Wildcard filter applied to session titles.

    .PARAMETER Speaker
        Wildcard filter applied to speaker names.

    .PARAMETER Room
        Wildcard filter applied to room names.

    .PARAMETER Date
        Event date in yyyy-MM-dd format.

    .PARAMETER EventId
        Sessionize event identifier. Defaults to PSConfEU 2027.

    .EXAMPLE
        Get-PSConfEUSession -Speaker '*Smith*'

        Finds sessions by speaker.

    .EXAMPLE
        Get-PSConfEUSession -Title '*PowerShell*' | Select-Object Title, StartsAt, Room, SpeakerNames

        Lists PowerShell sessions with their time, room, and speakers.
    #>
    [CmdletBinding()]
    param (
        [Parameter()]
        [string] $Title,

        [Parameter()]
        [string] $Speaker,

        [Parameter()]
        [string] $Room,

        [Parameter()]
        [string] $Date,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = '9d68ehft',

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    Get-PSConfEUSchedule -EventId $EventId -Title $Title -Speaker $Speaker -Room $Room -Date $Date `
        -Output Object -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
}
