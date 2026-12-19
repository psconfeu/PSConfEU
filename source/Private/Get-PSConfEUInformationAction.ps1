function Get-PSConfEUInformationAction {
    <#
    .SYNOPSIS
        Gets the information action for messages that should be shown unless the user says otherwise.

    .DESCRIPTION
        Information messages are hidden by default. The messages of this module are meant to
        be seen, so they are shown unless the user chose an -InformationAction. That choice
        arrives as the preference variable, also when it was made on a command that calls
        another command of this module.
    #>
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ActionPreference])]
    param (
        # $PSBoundParameters of the calling command.
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $BoundParameters,

        # $InformationPreference of the calling command.
        [Parameter(Mandatory)]
        [System.Management.Automation.ActionPreference] $Preference
    )

    if (-not $BoundParameters.ContainsKey('InformationAction') -and $Preference -eq 'SilentlyContinue') {
        return [System.Management.Automation.ActionPreference]::Continue
    }
    $Preference
}