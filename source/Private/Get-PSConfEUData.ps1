$script:PSConfEUCache = @{}

function Get-PSConfEUData {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string] $EventId,

        [Parameter()]
        [ValidateSet('All', 'Sessions', 'Speakers', 'Rooms')]
        [string] $Resource = 'All',

        [Parameter()]
        [ValidateRange(0, 1440)]
        [int] $CacheDurationMinutes = 5,

        [Parameter()]
        [switch] $NoCache
    )

    $cacheKey = '{0}:{1}' -f $EventId, $Resource
    if (-not $NoCache -and $CacheDurationMinutes -gt 0 -and $script:PSConfEUCache.ContainsKey($cacheKey)) {
        $cached = $script:PSConfEUCache[$cacheKey]
        if ($cached.ExpiresAt -gt [datetime]::UtcNow) {
            return $cached.Data
        }
        $script:PSConfEUCache.Remove($cacheKey)
    }

    $uri = 'https://sessionize.com/api/v2/{0}/view/{1}' -f [uri]::EscapeDataString($EventId), $Resource
    $data = Invoke-RestMethod -Uri $uri -Method Get -TimeoutSec 30 -ErrorAction Stop
    if ($null -eq $data) {
        throw "Sessionize returned an empty response for event '$EventId' ($Resource)."
    }

    if (-not $NoCache -and $CacheDurationMinutes -gt 0) {
        $script:PSConfEUCache[$cacheKey] = @{
            Data      = $data
            ExpiresAt = [datetime]::UtcNow.AddMinutes($CacheDurationMinutes)
        }
    }

    return $data
}

function Get-PSConfEUProperty {
    [CmdletBinding()]
    param (
        [Parameter()]
        [AllowNull()]
        [object] $InputObject,

        [Parameter(Mandatory)]
        [string] $Name
    )

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        foreach ($key in $InputObject.Keys) {
            if ([string]::Equals([string]$key, $Name, [System.StringComparison]::OrdinalIgnoreCase)) {
                return $InputObject[$key]
            }
        }
        return $null
    }

    $property = $InputObject.PSObject.Properties[$Name]
    if ($null -ne $property) {
        return $property.Value
    }
    return $null
}

function ConvertTo-PSConfEUSession {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [object] $Data
    )

    $speakersById = @{}
    foreach ($speaker in @((Get-PSConfEUProperty -InputObject $Data -Name 'speakers'))) {
        $speakerId = Get-PSConfEUProperty -InputObject $speaker -Name 'id'
        if ($null -ne $speakerId) {
            $speakersById[[string]$speakerId] = $speaker
        }
    }

    $roomsById = @{}
    foreach ($room in @((Get-PSConfEUProperty -InputObject $Data -Name 'rooms'))) {
        $roomId = Get-PSConfEUProperty -InputObject $room -Name 'id'
        if ($null -ne $roomId) {
            $roomsById[[string]$roomId] = $room
        }
    }

    foreach ($session in @((Get-PSConfEUProperty -InputObject $Data -Name 'sessions'))) {
        $startsAtValue = Get-PSConfEUProperty -InputObject $session -Name 'startsAt'
        $endsAtValue = Get-PSConfEUProperty -InputObject $session -Name 'endsAt'
        if (-not $startsAtValue -or -not $endsAtValue) {
            continue
        }

        $startsAt = [datetimeoffset]::Parse([string]$startsAtValue)
        $endsAt = [datetimeoffset]::Parse([string]$endsAtValue)
        $sessionRoomId = Get-PSConfEUProperty -InputObject $session -Name 'roomId'
        if ($null -eq $sessionRoomId) {
            $sessionRoomId = Get-PSConfEUProperty -InputObject $session -Name 'roomID'
        }
        $roomName = Get-PSConfEUProperty -InputObject $session -Name 'room'
        if ($roomName -isnot [string]) {
            $roomName = Get-PSConfEUProperty -InputObject $roomName -Name 'name'
        }
        if (-not $roomName -and $null -ne $sessionRoomId -and $roomsById.ContainsKey([string]$sessionRoomId)) {
            $roomName = Get-PSConfEUProperty -InputObject $roomsById[[string]$sessionRoomId] -Name 'name'
        }

        $speakerNames = foreach ($speakerReference in @((Get-PSConfEUProperty -InputObject $session -Name 'speakers'))) {
            $speakerId = Get-PSConfEUProperty -InputObject $speakerReference -Name 'id'
            if ($null -eq $speakerId) {
                $speakerId = $speakerReference
            }
            $speaker = $null
            if ($null -ne $speakerId -and $speakersById.ContainsKey([string]$speakerId)) {
                $speaker = $speakersById[[string]$speakerId]
            }
            elseif ($speakerReference -isnot [string]) {
                $speaker = $speakerReference
            }

            if ($null -ne $speaker) {
                $fullName = Get-PSConfEUProperty -InputObject $speaker -Name 'fullName'
                if (-not $fullName) {
                    $fullName = '{0} {1}' -f (Get-PSConfEUProperty -InputObject $speaker -Name 'firstName'),
                    (Get-PSConfEUProperty -InputObject $speaker -Name 'lastName')
                    $fullName = $fullName.Trim()
                }
                if ($fullName) {
                    $fullName
                }
            }
        }

        [pscustomobject]@{
            Id             = Get-PSConfEUProperty -InputObject $session -Name 'id'
            Title          = Get-PSConfEUProperty -InputObject $session -Name 'title'
            Description    = Get-PSConfEUProperty -InputObject $session -Name 'description'
            StartsAt       = $startsAt
            EndsAt         = $endsAt
            Date           = $startsAt.ToString('yyyy-MM-dd')
            Day            = $startsAt.DayOfWeek.ToString()
            StartTime      = $startsAt.ToString('HH:mm')
            EndTime        = $endsAt.ToString('HH:mm')
            Room           = $roomName
            RoomId         = $sessionRoomId
            Speakers       = @($speakerNames)
            SpeakerNames   = @($speakerNames) -join ', '
            IsServiceSession = Get-PSConfEUProperty -InputObject $session -Name 'isServiceSession'
            Track           = Get-PSConfEUProperty -InputObject $session -Name 'track'
        }
    }
}
