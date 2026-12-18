function ConvertTo-PSConfEUDateTime {
    <#
    .SYNOPSIS
        Converts a Sessionize timestamp to a DateTime without involving the current culture.

    .DESCRIPTION
        PowerShell 7 has already turned JSON timestamps into DateTime values, while Windows
        PowerShell leaves them as ISO 8601 strings. Both must give the same answer, whatever
        the culture of the machine.
    #>
    [OutputType([datetime])]
    param (
        [Parameter()]
        [AllowNull()]
        [object] $Value
    )

    if ($null -eq $Value) {
        return $null
    }
    if ($Value -is [datetime]) {
        return $Value
    }
    if ($Value -is [datetimeoffset]) {
        return $Value.DateTime
    }
    $text = [string] $Value
    if ([string]::IsNullOrWhiteSpace($text)) {
        return $null
    }
    [datetime]::Parse($text, [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)
}
