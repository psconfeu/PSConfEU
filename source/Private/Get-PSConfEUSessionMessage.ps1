function Get-PSConfEUSessionMessage {
    <#
    .SYNOPSIS
        Gets the easter egg messages for a session query.

    .DESCRIPTION
        Returns the lines that Get-PSConfEUSession writes to the information stream before
        its results. Nothing in here changes the results.

        A word that is distinctive, like Pester or beard, is found anywhere in the search
        text. A word that is also part of other words, like AI or cmd, has to be the whole
        search text.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        # The cache entry of the event, from Get-PSConfEUData.
        [Parameter(Mandatory)]
        [hashtable] $Entry,

        [Parameter(Mandatory)]
        [string] $EventId,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Search,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Title,

        [Parameter()]
        [datetime] $Date,

        [Parameter()]
        [int] $ResultCount
    )

    $data = $Entry.Data
    $now = Get-PSConfEUNow
    # The search text without the wildcards around it, for the words that must match whole.
    $word = $Search.Trim('*', ' ')

    if ($ResultCount -gt 0 -and $data.speakers.fullName -contains $script:PSConfEUFred.Name) {
        "Don't miss Fred's additional sessions."
    }

    if ($Search -like '*Pester*' -or $Title -like '*Pester*') {
        $script:PSConfEUPesterMessage
    }

    if ($Search -like '*beard*') {
        'You are looking for Rob. Follow the laughter.'
    }

    # Coffee and beer come from the real schedule: the next break or party that has not started.
    $drinks = @(
        @{ Search = '*coffee*'; Name = 'coffee'; Titles = '*coffee*'; NotYet = 'Coffee is not on the schedule yet. Bring your own for now.'; Over = 'The coffee breaks are over. There must be a kettle somewhere.' }
        @{ Search = '*beer*'; Name = 'beer'; Titles = '*beer*', '*party*', '*pub*'; NotYet = 'Beer is not on the schedule yet. Patience.'; Over = 'The party is over. The bar may not be.' }
    )
    foreach ($drink in $drinks) {
        if ($Search -notlike $drink.Search) {
            continue
        }
        $breaks = foreach ($session in $Entry.Sessions) {
            if ($null -eq $session.StartsAt) {
                continue
            }
            foreach ($pattern in $drink.Titles) {
                if ($session.Title -like $pattern) {
                    $session
                    break
                }
            }
        }
        $breaks = @($breaks)
        $next = foreach ($session in $breaks) {
            $current = if ($session.StartsAt.Kind -eq 'Utc') { $now.ToUniversalTime() } else { $now }
            if ($session.StartsAt -gt $current) {
                $session
                break
            }
        }
        if ($null -ne $next) {
            $when = $next.StartTime
            if ($next.StartsAt.Date -ne $now.Date) {
                $when = '{0} on {1}' -f $next.StartTime, $next.StartsAt.ToString('dddd d MMMM', [cultureinfo]::InvariantCulture)
            }
            $where = if ($next.Room) { ' in {0}' -f $next.Room } else { '' }
            'Next {0} is at {1}{2}: {3}.' -f $drink.Name, $when, $where, $next.Title
        }
        elseif ($breaks.Count -gt 0) {
            $drink.Over
        }
        else {
            $drink.NotYet
        }
    }

    if ($Search -like '*Write-Host*') {
        '"Write-Host is almost always the wrong thing to do because it interferes with automation."'
        '    Jeffrey Snover, "Write-Host Considered Harmful", 2013'
        'He has since made peace with it. This message was written with Write-Information, just in case.'
    }

    if ($Search -like '*Monad*' -or $Title -like '*Monad*') {
        $script:PSConfEUMonadArt
    }

    if ($word -eq 'AI') {
        'This result was written by a human. Probably.'
    }
    if ($word -eq 'sleep') {
        'Not on the schedule. Try again after the conference.'
    }
    if ($word -eq '42') {
        'The answer. But what was the question?'
    }
    if ($ResultCount -eq 0 -and $word -in 'VBScript', 'cmd', 'batch') {
        'No sessions found. This is a PowerShell conference.'
    }

    # A date outside the conference gets a countdown instead of silence.
    if ($PSBoundParameters.ContainsKey('Date')) {
        $eventDate = Get-PSConfEUEventDate -Data $data -EventId $EventId
        if ($null -ne $eventDate) {
            $invariant = [cultureinfo]::InvariantCulture
            $name = 'PSConfEU {0}' -f $eventDate.Start.Year
            if ($Date.Date -lt $eventDate.Start -and $now.Date -lt $eventDate.Start) {
                $days = ($eventDate.Start - $now.Date).Days
                $unit = if ($days -eq 1) { 'day' } else { 'days' }
                '{0} starts on {1}. Only {2} {3} to go.' -f $name, $eventDate.Start.ToString('dddd d MMMM yyyy', $invariant), $days, $unit
            }
            elseif ($Date.Date -gt $eventDate.End) {
                $nextStart = $script:PSConfEUNextEventStart
                if ($EventId -eq $script:PSConfEUDefaultEventId -and $null -ne $nextStart -and $now.Date -lt $nextStart) {
                    $days = ($nextStart - $now.Date).Days
                    $unit = if ($days -eq 1) { 'day' } else { 'days' }
                    '{0} ends on {1}. The next one starts in {2} {3}.' -f $name, $eventDate.End.ToString('d MMMM', $invariant), $days, $unit
                }
                else {
                    '{0} ends on {1}. See you next year.' -f $name, $eventDate.End.ToString('d MMMM', $invariant)
                }
            }
        }
    }
}
