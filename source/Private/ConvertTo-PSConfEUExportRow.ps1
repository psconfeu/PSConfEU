function ConvertTo-PSConfEUExportRow {
    <#
    .SYNOPSIS
        Reshapes PSConfEU.Session objects for JSON, CSV, HTML and Excel exports.

    .DESCRIPTION
        Puts the schedule columns first and the long description last, and writes dates as
        ISO 8601 text so that an export reads the same on every culture and PowerShell edition.
        Unless KeepArrays is used, multi-value properties are joined into one cell, because
        Export-Csv and ConvertTo-Html would otherwise write 'System.String[]'.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory, ValueFromPipeline)]
        [object] $Session,

        [Parameter()]
        [switch] $KeepArrays
    )

    begin {
        $first = 'Date', 'Day', 'StartTime', 'EndTime', 'Room', 'Title', 'SpeakerNames'
        $last = 'Description', 'Status', 'IsServiceSession', 'IsPlenumSession', 'LiveUrl', 'RecordingUrl', 'StartsAt', 'EndsAt', 'Id'
        # Duplicates of other columns, or of no use outside the pipeline.
        $skip = 'Speakers', 'SpeakerIds', 'RoomId', 'Duration'
    }

    process {
        $names = $Session.PSObject.Properties.Name
        $ordered = @(
            $first
            $names | Where-Object { $_ -notin $first -and $_ -notin $last -and $_ -notin $skip }
            $last
        )

        $row = [ordered]@{}
        foreach ($name in $ordered) {
            $value = $Session.$name
            if ($value -is [datetime]) {
                $value = $value.ToString('s')
            }
            elseif ($value -is [array] -and -not $KeepArrays) {
                $value = $value -join ', '
            }
            $row[$name] = $value
        }
        if ($KeepArrays) {
            $row['Speakers'] = $Session.Speakers
        }
        [pscustomobject] $row
    }
}
