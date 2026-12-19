function Get-PSConfEUHallwayTrack {
    <#
    .SYNOPSIS
        Suggests a PSConfEU speaker to go and talk to.

    .DESCRIPTION
        The best track of every conference is the hallway. This command picks a speaker at
        random, returns them, and suggests one of their sessions to ask about. Sessions that
        were declined are not suggested.

    .PARAMETER EventId
        The Sessionize event ID. Defaults to PSConfEU 2027.

    .PARAMETER CacheDurationMinutes
        How long data from Sessionize is reused before it is requested again. Defaults to 5.

    .PARAMETER NoCache
        Requests fresh data from Sessionize now, and replaces what is in the cache.

    .EXAMPLE
        Get-PSConfEUHallwayTrack

        Picks a speaker and suggests what to ask them about.

    .EXAMPLE
        Get-PSConfEUHallwayTrack | Format-List FullName, TagLine, Bio

        Picks a speaker and shows who they are, so you know who to look for.

    .OUTPUTS
        PSConfEU.Speaker
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Speaker')]
    param (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $EventId = $script:PSConfEUDefaultEventId,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $speakers = @(Get-PSConfEUSpeaker -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache)
    $entry = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes 1440

    # The titles a speaker can be asked about: their sessions that were not declined.
    $topicTitle = @{}
    foreach ($session in $entry.Data.sessions) {
        if ($session.status -notlike 'Decline*') {
            $topicTitle[[string] $session.id] = ([string] $session.title).Trim()
        }
    }
    $candidates = foreach ($speaker in $speakers) {
        $topics = @(foreach ($sessionId in $speaker.SessionIds) { if ($topicTitle[$sessionId]) { $topicTitle[$sessionId] } })
        if ($topics.Count -gt 0) {
            @{ Speaker = $speaker; Topics = $topics }
        }
    }
    $candidates = @($candidates)
    if ($candidates.Count -eq 0) {
        return
    }

    $choice = Get-Random -InputObject $candidates
    $topic = Get-Random -InputObject $choice.Topics
    $informationAction = Get-PSConfEUInformationAction -BoundParameters $PSBoundParameters -Preference $InformationPreference
    $message = "Go and say hello to {0}. Ask about '{1}'." -f $choice.Speaker.FullName, $topic
    Write-Information -MessageData $message -InformationAction $informationAction

    $choice.Speaker
}