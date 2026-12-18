function Get-PSConfEULookup {
    <#
    .SYNOPSIS
        Builds the hashtables used to resolve Sessionize IDs to names.

    .DESCRIPTION
        Sessionize links sessions to speakers, rooms, category items and questions by ID.
        Each lookup is built once per call so that resolving an ID is a hashtable read,
        not a scan of the whole collection.

        Categories and questions are defined by the organisers and change every year, so
        each one becomes a property named after its title, for example 'Session format'
        becomes SessionFormat.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory)]
        [object] $Data
    )

    $lookup = @{
        SpeakerName               = @{}
        SessionTitle              = @{}
        RoomName                  = @{}
        CategoryItem              = @{}
        SessionCategoryProperties = [System.Collections.Generic.List[string]]::new()
        SpeakerCategoryProperties = [System.Collections.Generic.List[string]]::new()
        QuestionProperty          = @{}
        SessionQuestionProperties = [System.Collections.Generic.List[string]]::new()
        SpeakerQuestionProperties = [System.Collections.Generic.List[string]]::new()
    }

    foreach ($room in $Data.rooms) {
        $lookup.RoomName[[string] $room.id] = $room.name
    }

    foreach ($category in $Data.categories) {
        $property = ConvertTo-PSConfEUPropertyName -Name $category.title
        if (-not $property) {
            continue
        }
        # Indexing by key rather than assigning from an if expression, which would unroll the (empty) list.
        $kind = if ($category.type -eq 'speaker') { 'SpeakerCategoryProperties' } else { 'SessionCategoryProperties' }
        $properties = $lookup[$kind]
        if (-not $properties.Contains($property)) {
            $properties.Add($property)
        }
        foreach ($item in $category.items) {
            $lookup.CategoryItem[[string] $item.id] = @{ Property = $property; Name = $item.name }
        }
    }

    foreach ($question in $Data.questions) {
        $property = ConvertTo-PSConfEUPropertyName -Name $question.question
        if ($property) {
            $lookup.QuestionProperty[[string] $question.id] = $property
        }
    }

    # Sessionize does not say whether a question was put to sessions or to speakers, so
    # each kind of object gets a property only for the questions it has answers to.
    $answeredBySession = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($session in $Data.sessions) {
        $lookup.SessionTitle[[string] $session.id] = $session.title
        foreach ($answer in $session.questionAnswers) {
            $null = $answeredBySession.Add([string] $answer.questionId)
        }
    }
    $answeredBySpeaker = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($speaker in $Data.speakers) {
        $name = $speaker.fullName
        if (-not $name) {
            $name = ('{0} {1}' -f $speaker.firstName, $speaker.lastName).Trim()
        }
        $lookup.SpeakerName[[string] $speaker.id] = $name
        foreach ($answer in $speaker.questionAnswers) {
            $null = $answeredBySpeaker.Add([string] $answer.questionId)
        }
    }
    foreach ($question in $Data.questions) {
        $property = $lookup.QuestionProperty[[string] $question.id]
        if (-not $property) {
            continue
        }
        if ($answeredBySession.Contains([string] $question.id) -and -not $lookup.SessionQuestionProperties.Contains($property)) {
            $lookup.SessionQuestionProperties.Add($property)
        }
        if ($answeredBySpeaker.Contains([string] $question.id) -and -not $lookup.SpeakerQuestionProperties.Contains($property)) {
            $lookup.SpeakerQuestionProperties.Add($property)
        }
    }

    $lookup
}
