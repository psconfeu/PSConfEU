function Get-PSConfEUNow {
    <#
    .SYNOPSIS
        Gets the current date and time. A function of its own so that tests can choose the time.
    #>
    [CmdletBinding()]
    [OutputType([datetime])]
    param ()

    Get-Date
}