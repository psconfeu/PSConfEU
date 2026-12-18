function ConvertTo-PSConfEUSpeaker {
    <#
    .SYNOPSIS
        Converts the Sessionize "All" view into PSConfEU.Speaker objects.

    .DESCRIPTION
        Resolves the session, category and question IDs of each speaker to their names.
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Speaker')]
    param (
        [Parameter(Mandatory)]
        [object] $Data
    )

    $lookup = Get-PSConfEULookup -Data $Data

    foreach ($speaker in $Data.speakers) {
        $sessionIds = [string[]] @(foreach ($sessionId in $speaker.sessions) { $sessionId })
        $sessionTitles = [string[]] @(
            foreach ($sessionId in $sessionIds) {
                if ($lookup.SessionTitle[$sessionId]) {
                    $lookup.SessionTitle[$sessionId]
                }
            }
        )

        $properties = [ordered]@{
            PSTypeName     = 'PSConfEU.Speaker'
            Id             = [string] $speaker.id
            FullName       = $lookup.SpeakerName[[string] $speaker.id]
            FirstName      = $speaker.firstName
            LastName       = $speaker.lastName
            TagLine        = $speaker.tagLine
            Bio            = $speaker.bio
            ProfilePicture = $speaker.profilePicture
            IsTopSpeaker   = [bool] $speaker.isTopSpeaker
            Links          = @(foreach ($link in $speaker.links) { $link })
            Sessions       = $sessionTitles
            SessionIds     = $sessionIds
        }

        $categoryValues = @{}
        foreach ($itemId in $speaker.categoryItems) {
            $item = $lookup.CategoryItem[[string] $itemId]
            if ($null -ne $item) {
                if (-not $categoryValues.ContainsKey($item.Property)) {
                    $categoryValues[$item.Property] = [System.Collections.Generic.List[string]]::new()
                }
                $categoryValues[$item.Property].Add($item.Name)
            }
        }
        foreach ($property in $lookup.SpeakerCategoryProperties) {
            if (-not $properties.Contains($property)) {
                # Always a string array, also when it has one value or none.
                $values = [string[]] @()
                if ($categoryValues.ContainsKey($property)) {
                    $values = $categoryValues[$property].ToArray()
                }
                $properties[$property] = $values
            }
        }

        $answers = @{}
        foreach ($answer in $speaker.questionAnswers) {
            $property = $lookup.QuestionProperty[[string] $answer.questionId]
            if ($property) {
                $answers[$property] = $answer.answerValue
            }
        }
        foreach ($property in $lookup.SpeakerQuestionProperties) {
            if (-not $properties.Contains($property)) {
                $properties[$property] = $answers[$property]
            }
        }

        [pscustomobject] $properties
    }
}
