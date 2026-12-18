function ConvertTo-PSConfEUPropertyName {
    <#
    .SYNOPSIS
        Converts a Sessionize category or question title to a PascalCase property name.

    .EXAMPLE
        ConvertTo-PSConfEUPropertyName -Name 'Session format'

        Returns SessionFormat.
    #>
    [OutputType([string])]
    param (
        [Parameter()]
        [AllowNull()]
        [AllowEmptyString()]
        [string] $Name
    )

    $words = foreach ($word in ($Name -split '[^\p{L}\p{Nd}]+')) {
        if ($word) {
            $word.Substring(0, 1).ToUpperInvariant() + $word.Substring(1)
        }
    }
    -join $words
}
