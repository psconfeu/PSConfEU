function Get-PSConfEUSpeaker {
    <#
    .SYNOPSIS
        Gets PSConfEU speakers.

    .DESCRIPTION
        Gets the speakers of PSConfEU from Sessionize as objects, sorted by name, with the
        titles of their sessions.

        The questions that the organisers asked speakers in Sessionize are added as
        properties named after the question.

    .PARAMETER Name
        Gets the speakers with these names. Wildcards are supported. Sessions from
        Get-PSConfEUSession can be piped to this parameter to get their speakers.

    .PARAMETER EventId
        The Sessionize event ID. Defaults to PSConfEU 2027.

    .PARAMETER CacheDurationMinutes
        How long data from Sessionize is reused before it is requested again. Defaults to 5.

    .PARAMETER NoCache
        Requests fresh data from Sessionize now, and replaces what is in the cache.

    .EXAMPLE
        Get-PSConfEUSpeaker

        Gets every speaker.

    .EXAMPLE
        Get-PSConfEUSpeaker -Name '*Smith*' | Format-List FullName, TagLine, Bio, Sessions

        Shows the details of every speaker whose name contains Smith.

    .EXAMPLE
        Get-PSConfEUSession -Search Pester | Get-PSConfEUSpeaker

        Gets the speakers of the sessions that mention Pester.

    .INPUTS
        PSConfEU.Session

    .OUTPUTS
        PSConfEU.Speaker
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Speaker')]
    param (
        [Parameter(Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('Speakers')]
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

    begin {
        $nameFilters = [System.Collections.Generic.List[string]]::new()
    }

    process {
        foreach ($filter in $Name) {
            if ($filter) {
                $nameFilters.Add($filter)
            }
        }
    }

    end {
        if ($MyInvocation.ExpectingInput -and $nameFilters.Count -eq 0) {
            # Nothing came down the pipeline, so there is nothing to look for.
            return
        }

        # Easter egg: the speaker 'Fred' is Friedrich Weinmann, and is shown as Fred.
        $showNickname = $false
        $patterns = foreach ($filter in $nameFilters) {
            if ($filter.Trim() -eq $script:PSConfEUFred.Nickname) {
                $showNickname = $true
                $filter = $script:PSConfEUFred.Name
            }
            [System.Management.Automation.WildcardPattern]::new($filter, [System.Management.Automation.WildcardOptions]::IgnoreCase)
        }

        $entry = Get-PSConfEUData -EventId $EventId -CacheDurationMinutes $CacheDurationMinutes -NoCache:$NoCache
        if ($null -eq $entry.Speakers) {
            # Converted and sorted once for each request to Sessionize.
            $entry.Speakers = @(ConvertTo-PSConfEUSpeaker -Data $entry.Data | Sort-Object -Property FullName)
        }

        foreach ($speaker in $entry.Speakers) {
            if (-not $patterns) {
                # A copy, so that changing an object in the pipeline does not change the cache.
                $speaker.PSObject.Copy()
                continue
            }
            foreach ($pattern in $patterns) {
                if ($pattern.IsMatch($speaker.FullName)) {
                    $speaker = $speaker.PSObject.Copy()
                    if ($showNickname -and $speaker.FullName -eq $script:PSConfEUFred.Name) {
                        $speaker.FullName = $script:PSConfEUFred.Nickname
                    }
                    $speaker
                    break
                }
            }
        }
    }
}
