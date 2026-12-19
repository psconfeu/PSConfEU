# Everybody calls him Fred. Asking for the speaker 'Fred' finds him, and shows him as Fred.
$script:PSConfEUFred = @{
    Name     = 'Friedrich Weinmann'
    Nickname = 'Fred'
}

# Shown before the results of any search for Pester.
$script:PSConfEUPesterMessage = 'Go and talk with Jakub, he is here and he is always happy to talk about Pester.'

# Shown for any search for Monad. A drawing, not a likeness.
$script:PSConfEUMonadArt = @"

           .-~~~~~~~-.
         .'           '.
        /   _       _   \
       |  .---.   .---.  |
       |  | o |---| o |  |
       |  '---'   '---'  |
       |        ^        |
        \    \_____/    /
         '.           .'
           '-._____.-'

   Jeffrey Snover, author of the Monad Manifesto (2002),
   where PowerShell began.

   PS C:\> Get-Process | Where-Object Name -eq 'Monad' | Rename-Item -NewName 'PowerShell'

"@

function Get-PSConfEUEasterEgg {
    <#
    .SYNOPSIS
        Gets the sessions that are not in Sessionize, but should be.

    .DESCRIPTION
        Returns extra sessions when the speaker filter of Get-PSConfEUSession selects one
        particular speaker and nobody else.

        The extra sessions never have a time or a room. Get-PSConfEUSchedule and its exports
        only contain sessions with a time, so they stay exactly what Sessionize says.
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Session')]
    param (
        [Parameter(Mandatory)]
        [object] $Data,

        # The converted sessions of the event. The first one is the template for the properties.
        [Parameter()]
        [object[]] $Session,

        [Parameter()]
        [System.Management.Automation.WildcardPattern[]] $SpeakerPattern
    )

    if (-not $Session -or -not $SpeakerPattern) {
        return
    }

    # More things Fred wants to share: only when the filter finds Fred and nobody else.
    $fred = $script:PSConfEUFred.Name
    $selected = foreach ($speaker in $Data.speakers) {
        foreach ($pattern in $SpeakerPattern) {
            if ($pattern.IsMatch([string] $speaker.fullName)) {
                $speaker
                break
            }
        }
    }
    $selected = @($selected)
    if ($selected.Count -ne 1 -or $selected[0].fullName -ne $fred) {
        return
    }

    # Use the name the organisers gave the open stage format, when there is one.
    $openStage = foreach ($category in $Data.categories) {
        foreach ($item in $category.items) {
            if ($item.name -like '*Open*Stage*') {
                $item.name
            }
        }
    }
    $openStage = @($openStage) | Select-Object -First 1

    $eggs = @(
        @{
            Title       = 'More things Fred wants to share'
            Description = 'The session ended. Fred did not. Find him at the open stage for everything that did not fit into the slot.'
            OneLiner    = 'There was not enough time. There is never enough time.'
        }
        @{
            Title       = 'Even more things Fred wants to share'
            Description = 'A continuation of the continuation. Bring questions, Fred brings the answers and three more modules.'
            OneLiner    = 'One more thing. Then another one.'
        }
        @{
            Title       = 'Still more things Fred wants to share'
            Description = 'Nobody asked for a part three. Everybody came anyway.'
            OneLiner    = 'You will leave with a longer to-do list than you arrived with.'
        }
        @{
            Title       = 'The remaining things Fred wants to share (part 1 of many)'
            Description = 'An honest attempt to finish. It will not finish. See you at the bar for part 2.'
            OneLiner    = 'To be continued, as always.'
        }
    )

    $number = 0
    foreach ($egg in $eggs) {
        $number++
        # A copy of a real session with every value emptied, so that the properties are
        # the same as those of every other session.
        $result = $Session[0].PSObject.Copy()
        foreach ($property in $result.PSObject.Properties) {
            if ($property.Value -is [string[]]) {
                $property.Value = [string[]] @()
            }
            elseif ($property.Value -is [bool]) {
                $property.Value = $false
            }
            else {
                $property.Value = $null
            }
        }

        $result.Id = 'fred-{0}' -f $number
        $result.Title = $egg.Title
        $result.Description = $egg.Description
        $result.Speakers = [string[]] @($fred)
        $result.SpeakerNames = $fred
        $result.SpeakerIds = [string[]] @([string] $selected[0].id)
        $result.Status = 'Inevitable'
        if ($openStage -and $null -ne $result.PSObject.Properties['SessionFormat']) {
            $result.SessionFormat = [string[]] @($openStage)
        }
        if ($null -ne $result.PSObject.Properties['OneLiner']) {
            $result.OneLiner = $egg.OneLiner
        }
        $result
    }
}
