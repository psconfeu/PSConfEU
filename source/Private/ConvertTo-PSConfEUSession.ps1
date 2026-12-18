function ConvertTo-PSConfEUSession {
    <#
    .SYNOPSIS
        Converts the Sessionize "All" view into PSConfEU.Session objects.

    .DESCRIPTION
        Resolves speaker, room, category and question IDs to their names. Sessions that
        have not been given a time yet are kept, with empty schedule properties.
    #>
    [CmdletBinding()]
    [OutputType('PSConfEU.Session')]
    param (
        [Parameter(Mandatory)]
        [object] $Data
    )

    $lookup = Get-PSConfEULookup -Data $Data

    foreach ($session in $Data.sessions) {
        $startsAt = ConvertTo-PSConfEUDateTime -Value $session.startsAt
        $endsAt = ConvertTo-PSConfEUDateTime -Value $session.endsAt

        $speakerIds = [string[]] @(foreach ($speakerId in $session.speakers) { $speakerId })
        $speakerNames = [string[]] @(
            foreach ($speakerId in $speakerIds) {
                if ($lookup.SpeakerName[$speakerId]) {
                    $lookup.SpeakerName[$speakerId]
                }
            }
        )

        # Assigned up front: Windows PowerShell cannot parse an if statement as a value in
        # a multi-line hashtable literal.
        $date = $day = $startTime = $endTime = $duration = $roomName = $null
        if ($null -ne $startsAt) {
            $date = $startsAt.ToString('yyyy-MM-dd')
            $day = $startsAt.DayOfWeek.ToString()
            $startTime = $startsAt.ToString('HH:mm')
        }
        if ($null -ne $endsAt) {
            $endTime = $endsAt.ToString('HH:mm')
        }
        if ($null -ne $startsAt -and $null -ne $endsAt) {
            $duration = $endsAt - $startsAt
        }
        if ($null -ne $session.roomId) {
            $roomName = $lookup.RoomName[[string] $session.roomId]
        }

        $properties = [ordered]@{
            PSTypeName       = 'PSConfEU.Session'
            Id               = [string] $session.id
            Title            = ([string] $session.title).Trim()
            Description      = $session.description
            StartsAt         = $startsAt
            EndsAt           = $endsAt
            Date             = $date
            Day              = $day
            StartTime        = $startTime
            EndTime          = $endTime
            Duration         = $duration
            Room             = $roomName
            RoomId           = $session.roomId
            Speakers         = $speakerNames
            SpeakerNames     = $speakerNames -join ', '
            SpeakerIds       = $speakerIds
            Status           = $session.status
            IsServiceSession = [bool] $session.isServiceSession
            IsPlenumSession  = [bool] $session.isPlenumSession
            LiveUrl          = $session.liveUrl
            RecordingUrl     = $session.recordingUrl
        }

        # Every session gets every category and question property, so that the objects are
        # uniform for Export-Csv, Format-Table and Where-Object.
        $categoryValues = @{}
        foreach ($itemId in $session.categoryItems) {
            $item = $lookup.CategoryItem[[string] $itemId]
            if ($null -ne $item) {
                if (-not $categoryValues.ContainsKey($item.Property)) {
                    $categoryValues[$item.Property] = [System.Collections.Generic.List[string]]::new()
                }
                $categoryValues[$item.Property].Add($item.Name)
            }
        }
        foreach ($property in $lookup.SessionCategoryProperties) {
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
        foreach ($answer in $session.questionAnswers) {
            $property = $lookup.QuestionProperty[[string] $answer.questionId]
            if ($property) {
                $answers[$property] = $answer.answerValue
            }
        }
        foreach ($property in $lookup.SessionQuestionProperties) {
            if (-not $properties.Contains($property)) {
                $properties[$property] = $answers[$property]
            }
        }

        [pscustomobject] $properties
    }
}
