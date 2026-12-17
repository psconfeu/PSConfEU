function Get-PSConfEURoom {
    <#
    .SYNOPSIS
        Gets PSConfEU rooms.

    .DESCRIPTION
        Returns room records from the Sessionize 2027 event API.

    .PARAMETER Name
        Wildcard filter applied to room names.

    .PARAMETER EventId
        Sessionize event identifier. Defaults to PSConfEU 2027.

    .EXAMPLE
        Get-PSConfEURoom

        Lists all PSConfEU conference rooms.

    .EXAMPLE
        Get-PSConfEURoom -Name '*Main*'

        Finds rooms whose names contain Main.
    #>
    [CmdletBinding()]
    param (
        [Parameter()]
        [string] $Name,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = '9d68ehft',

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $data = Get-PSConfEUData -EventId $EventId -Resource Rooms `
        -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
    foreach ($room in @($data)) {
        $roomName = Get-PSConfEUProperty -InputObject $room -Name 'name'
        if (-not $Name -or $roomName -like $Name) {
            $room
        }
    }
}
