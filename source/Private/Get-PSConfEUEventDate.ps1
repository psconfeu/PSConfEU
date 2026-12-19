function Get-PSConfEUEventDate {
    <#
    .SYNOPSIS
        Gets the first and the last day of an event.

    .DESCRIPTION
        Reads the days from the schedule when Sessionize has one. Before the schedule is
        published it uses the announced dates in $script:PSConfEUEventDates, and returns
        nothing for an event that is not in there.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory)]
        [object] $Data,

        [Parameter(Mandatory)]
        [string] $EventId
    )

    $start = $null
    $end = $null
    foreach ($session in $Data.sessions) {
        $startsAt = ConvertTo-PSConfEUDateTime -Value $session.startsAt
        if ($null -eq $startsAt) {
            continue
        }
        $endsAt = ConvertTo-PSConfEUDateTime -Value $session.endsAt
        if ($null -eq $endsAt) {
            $endsAt = $startsAt
        }
        if ($null -eq $start -or $startsAt.Date -lt $start) {
            $start = $startsAt.Date
        }
        if ($null -eq $end -or $endsAt.Date -gt $end) {
            $end = $endsAt.Date
        }
    }

    if ($null -ne $start) {
        return @{ Start = $start; End = $end }
    }
    $script:PSConfEUEventDates[$EventId]
}