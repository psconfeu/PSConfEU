function Get-PSConfEUCompletion {
    <#
    .SYNOPSIS
        Gets the tab completions for a parameter of the PSConfEU commands.

    .DESCRIPTION
        Completes speaker names, room names, session titles and schedule dates from the
        Sessionize data. Values that start with the typed text come first, followed by
        values that contain it, so typing a surname finds the speaker.

        Tab completion must never write an error into the prompt, so when Sessionize cannot
        be reached there are simply no completions.
    #>
    [CmdletBinding()]
    [OutputType([System.Management.Automation.CompletionResult])]
    param (
        [Parameter(Mandatory)]
        [ValidateSet('Speaker', 'Room', 'Title', 'Date')]
        [string] $Kind,

        [Parameter()]
        [AllowEmptyString()]
        [string] $WordToComplete,

        [Parameter()]
        [string] $EventId,

        # Only offer values of sessions that have a time, for Get-PSConfEUSchedule.
        [Parameter()]
        [switch] $ScheduledOnly
    )

    if (-not $EventId) {
        $EventId = $script:PSConfEUDefaultEventId
    }
    try {
        $data = (Get-PSConfEUData -EventId $EventId).Data
    }
    catch {
        return
    }

    $sessions = foreach ($session in $data.sessions) {
        if (-not $ScheduledOnly -or $session.startsAt) {
            $session
        }
    }

    # Name is what is completed, ToolTip is shown by menu completion (Ctrl+Space).
    $candidates = switch ($Kind) {
        'Speaker' {
            $lookup = Get-PSConfEULookup -Data $data
            $speakerIds = @{}
            foreach ($session in $sessions) {
                foreach ($speakerId in $session.speakers) {
                    $speakerIds[[string] $speakerId] = $true
                }
            }
            foreach ($speaker in $data.speakers) {
                if ($speakerIds.ContainsKey([string] $speaker.id)) {
                    @{ Name = $lookup.SpeakerName[[string] $speaker.id]; ToolTip = $speaker.tagLine }
                }
            }
        }
        'Room' {
            foreach ($room in ($data.rooms | Sort-Object -Property sort, name)) {
                @{ Name = $room.name; ToolTip = $room.name }
            }
        }
        'Title' {
            $lookup = Get-PSConfEULookup -Data $data
            foreach ($session in $sessions) {
                $names = foreach ($speakerId in $session.speakers) { $lookup.SpeakerName[[string] $speakerId] }
                @{ Name = ([string] $session.title).Trim(); ToolTip = $names -join ', ' }
            }
        }
        'Date' {
            foreach ($session in $sessions) {
                $startsAt = ConvertTo-PSConfEUDateTime -Value $session.startsAt
                if ($null -ne $startsAt) {
                    @{ Name = $startsAt.ToString('yyyy-MM-dd'); ToolTip = $startsAt.ToString('dddd d MMMM yyyy', [cultureinfo]::InvariantCulture) }
                }
            }
        }
    }

    # The typed text can still have its opening quote, and is plain text, not a pattern.
    $typed = $WordToComplete.Trim("'", '"')
    $startsWith = [System.Collections.Generic.List[hashtable]]::new()
    $contains = [System.Collections.Generic.List[hashtable]]::new()
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($candidate in ($candidates | Sort-Object -Property { $_.Name })) {
        if (-not $candidate.Name -or -not $seen.Add($candidate.Name)) {
            continue
        }
        $index = $candidate.Name.IndexOf($typed, [System.StringComparison]::OrdinalIgnoreCase)
        if ($index -eq 0) {
            $startsWith.Add($candidate)
        }
        elseif ($index -gt 0) {
            $contains.Add($candidate)
        }
    }

    foreach ($candidate in @($startsWith) + @($contains)) {
        $text = $candidate.Name
        if ($Kind -ne 'Date') {
            # These parameters take wildcard patterns, and titles do contain [ ] and backticks.
            # WildcardPattern.Escape leaves backticks alone on Windows PowerShell.
            $text = $text -replace '([`*?\[\]])', '`$1'
        }
        if ($text -match '[^\w.:/-]') {
            $text = "'{0}'" -f $text.Replace("'", "''")
        }
        $toolTip = if ($candidate.ToolTip) { [string] $candidate.ToolTip } else { $candidate.Name }
        [System.Management.Automation.CompletionResult]::new(
            $text, $candidate.Name, [System.Management.Automation.CompletionResultType]::ParameterValue, $toolTip
        )
    }
}

# Registered here, at module scope, so that the completers can call the private functions on
# both Windows PowerShell and PowerShell. They are registered by command name, which does not
# need the commands to exist yet.
$script:PSConfEUCompleter = {
    param ($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)

    # PowerShell passes these five arguments by position; this one is not needed.
    $null = $commandAst

    $kind = switch ($parameterName) {
        'Name' { if ($commandName -eq 'Get-PSConfEURoom') { 'Room' } else { 'Speaker' } }
        default { $parameterName }
    }
    $completionParameters = @{
        Kind           = $kind
        WordToComplete = $wordToComplete
        EventId        = $fakeBoundParameters['EventId']
        ScheduledOnly  = $commandName -eq 'Get-PSConfEUSchedule'
    }
    Get-PSConfEUCompletion @completionParameters
}
foreach ($parameterName in 'Title', 'Speaker', 'Room', 'Date') {
    Register-ArgumentCompleter -CommandName Get-PSConfEUSession, Get-PSConfEUSchedule -ParameterName $parameterName -ScriptBlock $script:PSConfEUCompleter
}
Register-ArgumentCompleter -CommandName Get-PSConfEUSpeaker, Get-PSConfEURoom -ParameterName Name -ScriptBlock $script:PSConfEUCompleter
