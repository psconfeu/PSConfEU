function Get-PSConfEUSpeaker {
    <#
    .SYNOPSIS
        Gets PSConfEU speakers.

    .DESCRIPTION
        Returns speaker records from the Sessionize 2027 event API.

    .PARAMETER Name
        Wildcard filter applied to speaker names.

    .PARAMETER EventId
        Sessionize event identifier. Defaults to PSConfEU 2027.

    .EXAMPLE
        Get-PSConfEUSpeaker -Name '*Smith*'

        Finds speaker records by name.

    .EXAMPLE
        Get-PSConfEUSpeaker | Select-Object FullName, TagLine, Bio

        Displays speaker names, taglines, and biographies.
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

    $data = Get-PSConfEUData -EventId $EventId -Resource Speakers `
        -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
    foreach ($speaker in @($data)) {
        $fullName = Get-PSConfEUProperty -InputObject $speaker -Name 'fullName'
        if (-not $fullName) {
            $fullName = '{0} {1}' -f (Get-PSConfEUProperty -InputObject $speaker -Name 'firstName'),
            (Get-PSConfEUProperty -InputObject $speaker -Name 'lastName')
            $fullName = $fullName.Trim()
        }
        if (-not $Name -or $fullName -like $Name) {
            $speaker | Add-Member -NotePropertyName FullName -NotePropertyValue $fullName -Force
            $speaker
        }
    }
}
