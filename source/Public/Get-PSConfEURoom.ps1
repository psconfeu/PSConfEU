function Get-PSConfEURoom {
    <#
    .SYNOPSIS
        Gets PSConfEU rooms.

    .DESCRIPTION
        Gets the rooms of PSConfEU from Sessionize as objects, in the order the organisers
        gave them. Rooms are only available once the schedule has been built in Sessionize.

    .PARAMETER Name
        Gets the rooms with these names. Wildcards are supported.

    .PARAMETER EventId
        The Sessionize event ID. Defaults to PSConfEU 2027.

    .PARAMETER CacheDurationMinutes
        How long data from Sessionize is reused before it is requested again. Defaults to 5.

    .PARAMETER NoCache
        Requests fresh data from Sessionize now, and replaces what is in the cache.

    .EXAMPLE
        Get-PSConfEURoom

        Gets every room.

    .EXAMPLE
        Get-PSConfEURoom -Name '*Main*'

        Gets the rooms whose names contain Main.

    .OUTPUTS
        PSConfEU.Room
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Room')]
    param (
        [Parameter(Position = 0)]
        [SupportsWildcards()]
        [string[]] $Name,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = $script:PSConfEUDefaultEventId,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $patterns = foreach ($filter in $Name) {
        if ($filter) {
            [System.Management.Automation.WildcardPattern]::new($filter, [System.Management.Automation.WildcardOptions]::IgnoreCase)
        }
    }

    $entry = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache

    $rooms = foreach ($room in $entry.Data.rooms) {
        if ($patterns -and -not ($patterns | Where-Object { $_.IsMatch([string] $room.name) })) {
            continue
        }
        [pscustomobject]@{
            PSTypeName = 'PSConfEU.Room'
            Id         = $room.id
            Name       = $room.name
            Sort       = $room.sort
        }
    }

    $rooms | Sort-Object -Property Sort, Name
}
