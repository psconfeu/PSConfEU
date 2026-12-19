function Get-PSConfEUScheduleMessage {
    <#
    .SYNOPSIS
        Gets the time-aware easter egg messages for Get-PSConfEUSchedule.

    .DESCRIPTION
        Returns the lines that Get-PSConfEUSchedule writes to the information stream before
        its results: an April fool, a goodbye on the last day and, during the conference
        when the whole schedule was asked for, what is on now and what is next.

        Session times are the local times of the conference, and they are compared with the
        clock of this computer. That is right for somebody who is at the conference.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        # The scheduled sessions that are about to be returned, in running order.
        [Parameter()]
        [object[]] $Session,

        # The first and last day of the event, from Get-PSConfEUEventDate.
        [Parameter()]
        [hashtable] $EventDate,

        # The whole schedule was asked for, without any filter.
        [Parameter()]
        [switch] $Unfiltered
    )

    $now = Get-PSConfEUNow

    if ($now.Month -eq 4 -and $now.Day -eq 1) {
        'All sessions have moved to Room 404 (Not Found).'
        'April fool. The rooms below are the right ones.'
    }

    if ($null -eq $EventDate) {
        return
    }

    if ($now.Date -eq $EventDate.End) {
        'Go home. Hug your family. Submit a session for next year.'
    }

    if ($Unfiltered -and $now.Date -ge $EventDate.Start -and $now.Date -le $EventDate.End) {
        $onNow = [System.Collections.Generic.List[object]]::new()
        $next = [System.Collections.Generic.List[object]]::new()
        foreach ($item in $Session) {
            if ($null -eq $item.StartsAt -or $null -eq $item.EndsAt) {
                continue
            }
            $current = if ($item.StartsAt.Kind -eq 'Utc') { $now.ToUniversalTime() } else { $now }
            if ($item.StartsAt -le $current -and $item.EndsAt -gt $current) {
                $onNow.Add($item)
            }
            elseif ($item.StartsAt -gt $current -and ($next.Count -eq 0 -or $item.StartsAt -eq $next[0].StartsAt)) {
                # The sessions are in running order, so the first later one starts the next slot.
                $next.Add($item)
            }
        }

        foreach ($item in $onNow) {
            $where = if ($item.Room) { ' ({0})' -f $item.Room } else { '' }
            'On now: {0}{1}' -f $item.Title, $where
        }
        foreach ($item in $next) {
            $when = $item.StartTime
            if ($item.StartsAt.Date -ne $now.Date) {
                $when = '{0} {1}' -f $item.Day, $item.StartTime
            }
            $where = if ($item.Room) { ' ({0})' -f $item.Room } else { '' }
            'Next at {0}: {1}{2}' -f $when, $item.Title, $where
        }
    }
}