function Get-PSConfEUSession {
    <#
    .SYNOPSIS
        Gets PSConfEU sessions.

    .DESCRIPTION
        Gets the sessions of PSConfEU from Sessionize as objects, with the speaker, room and
        category IDs already resolved to names. All filters can be combined.

        Sessions are returned whether or not they have been given a time and a room yet. Use
        Get-PSConfEUSchedule for only the sessions that are on the schedule.

        The categories and questions that the organisers defined in Sessionize are added as
        properties named after their titles, for example SessionFormat and Technologies.

    .PARAMETER Title
        Gets sessions with this title. Wildcards are supported.

    .PARAMETER Speaker
        Gets sessions presented by these speakers. Wildcards are supported. Speakers from
        Get-PSConfEUSpeaker can be piped to this parameter.

    .PARAMETER Room
        Gets sessions in this room. Wildcards are supported.

    .PARAMETER Date
        Gets sessions that start on this day.

    .PARAMETER Search
        Gets sessions with this text anywhere in the title, description, speakers, room or
        categories. If you use wildcards the whole value has to match the pattern.

    .PARAMETER EventId
        The Sessionize event ID. Defaults to PSConfEU 2027.

    .PARAMETER CacheDurationMinutes
        How long data from Sessionize is reused before it is requested again. Defaults to 5.

    .PARAMETER NoCache
        Requests fresh data from Sessionize now, and replaces what is in the cache.

    .EXAMPLE
        Get-PSConfEUSession -Speaker '*Smith*'

        Gets the sessions of every speaker whose name contains Smith.

    .EXAMPLE
        Get-PSConfEUSession -Search Pester | Select-Object Title, SpeakerNames, SessionFormat

        Gets the sessions that mention Pester anywhere, with their speakers and format.

    .EXAMPLE
        Get-PSConfEUSpeaker -Name 'Ada Lovelace' | Get-PSConfEUSession

        Gets the sessions of a speaker from the pipeline.

    .EXAMPLE
        Get-PSConfEUSession -Date 2027-06-08 -Room 'Main*' | Format-Table StartTime, EndTime, Title

        Gets the sessions on one day in the rooms whose names start with Main.

    .INPUTS
        PSConfEU.Speaker

    .OUTPUTS
        PSConfEU.Session
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseOutputTypeCorrectly', '', Justification = 'The array holds PSConfEU.Session objects, which is declared. The rule cannot see custom type names.')]
    [CmdletBinding()]
    [OutputType('PSConfEU.Session')]
    param (
        [Parameter(Position = 0)]
        [SupportsWildcards()]
        [string] $Title,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('FullName')]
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
        [ValidateNotNullOrEmpty()]
        [string] $EventId = $script:PSConfEUDefaultEventId,

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    begin {
        $speakerFilters = [System.Collections.Generic.List[string]]::new()
    }

    process {
        foreach ($name in $Speaker) {
            if ($name) {
                $speakerFilters.Add($name)
            }
        }
    }

    end {
        if ($MyInvocation.ExpectingInput -and $speakerFilters.Count -eq 0) {
            # Nothing came down the pipeline, so there is nothing to look for.
            return
        }

        $searchText = $Search
        $ignoreCase = [System.Management.Automation.WildcardOptions]::IgnoreCase
        $titlePattern = if ($Title) { [System.Management.Automation.WildcardPattern]::new($Title, $ignoreCase) }
        $roomPattern = if ($Room) { [System.Management.Automation.WildcardPattern]::new($Room, $ignoreCase) }
        # Easter egg: the speaker 'Fred' is Friedrich Weinmann, and is shown as Fred.
        $showNickname = $false
        $speakerPatterns = foreach ($name in $speakerFilters) {
            if ($name.Trim() -eq $script:PSConfEUFred.Nickname) {
                $showNickname = $true
                $name = $script:PSConfEUFred.Name
            }
            [System.Management.Automation.WildcardPattern]::new($name, $ignoreCase)
        }
        $searchPattern = if ($Search) {
            if (-not [System.Management.Automation.WildcardPattern]::ContainsWildcardCharacters($Search)) {
                $Search = '*{0}*' -f [System.Management.Automation.WildcardPattern]::Escape($Search)
            }
            [System.Management.Automation.WildcardPattern]::new($Search, $ignoreCase)
        }
        $day = if ($PSBoundParameters.ContainsKey('Date')) { $Date.Date }

        $entry = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
        if ($null -eq $entry.Sessions) {
            # Converted and sorted once for each request to Sessionize: scheduled sessions
            # in running order, then the ones without a time yet.
            $entry.Sessions = @(
                ConvertTo-PSConfEUSession -Data $entry.Data |
                    Sort-Object -Property @{ Expression = { $null -eq $_.StartsAt } }, StartsAt, Room, Title
            )
        }

        $candidates = $entry.Sessions
        if ($speakerPatterns) {
            $candidates = @($candidates) + @(Get-PSConfEUEasterEgg -Data $entry.Data -Session $entry.Sessions -SpeakerPattern @($speakerPatterns))
        }

        $results = foreach ($session in $candidates) {
            if ($titlePattern -and -not $titlePattern.IsMatch($session.Title)) {
                continue
            }
            if ($roomPattern -and -not $roomPattern.IsMatch([string] $session.Room)) {
                continue
            }
            if ($null -ne $day -and ($null -eq $session.StartsAt -or $session.StartsAt.Date -ne $day)) {
                continue
            }
            if ($speakerPatterns) {
                $isMatch = $false
                :speaker foreach ($pattern in $speakerPatterns) {
                    foreach ($name in $session.Speakers) {
                        if ($pattern.IsMatch($name)) {
                            $isMatch = $true
                            break speaker
                        }
                    }
                }
                if (-not $isMatch) {
                    continue
                }
            }
            if ($searchPattern) {
                $isMatch = $false
                $searchable = @(
                    $session.Title
                    $session.Description
                    $session.Room
                    # Speakers and every category are string arrays.
                    foreach ($property in $session.PSObject.Properties) {
                        if ($property.Value -is [string[]] -and $property.Name -ne 'SpeakerIds') {
                            $property.Value
                        }
                    }
                )
                foreach ($candidate in $searchable) {
                    if ($candidate -and $searchPattern.IsMatch($candidate)) {
                        $isMatch = $true
                        break
                    }
                }
                if (-not $isMatch) {
                    continue
                }
            }
            # A copy, so that changing an object in the pipeline does not change the cache.
            $session = $session.PSObject.Copy()
            if ($showNickname -and $session.Speakers -contains $script:PSConfEUFred.Name) {
                $session.Speakers = [string[]] @(
                    foreach ($name in $session.Speakers) {
                        if ($name -eq $script:PSConfEUFred.Name) { $script:PSConfEUFred.Nickname } else { $name }
                    }
                )
                $session.SpeakerNames = $session.Speakers -join ', '
            }
            $session
        }
        $results = @($results)

        # Easter eggs. They go to the information stream, so they are shown before the
        # results without becoming one of them, and -InformationAction Ignore or 6>$null
        # silences them.
        $messageParameters = @{
            Entry       = $entry
            EventId     = $EventId
            Search      = $searchText
            Title       = $Title
            ResultCount = $results.Count
        }
        if ($PSBoundParameters.ContainsKey('Date')) {
            $messageParameters['Date'] = $Date
        }
        $informationAction = Get-PSConfEUInformationAction -BoundParameters $PSBoundParameters -Preference $InformationPreference
        foreach ($message in Get-PSConfEUSessionMessage @messageParameters) {
            Write-Information -MessageData $message -InformationAction $informationAction
        }

        $results
    }
}
