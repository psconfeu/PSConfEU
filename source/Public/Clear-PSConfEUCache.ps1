function Clear-PSConfEUCache {
    <#
    .SYNOPSIS
        Clears the Sessionize data that the PSConfEU module has cached.

    .DESCRIPTION
        The PSConfEU commands keep the data from Sessionize in memory for a few minutes so
        that they do not request it again for every command. This command removes that data,
        so the next command requests it from Sessionize again.

    .EXAMPLE
        Clear-PSConfEUCache

        Clears the cache.

    .EXAMPLE
        Clear-PSConfEUCache; Get-PSConfEUSchedule

        Clears the cache and gets the schedule as it is in Sessionize now.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param ()

    # Target and action for -WhatIf and -Verbose, then the question and caption for -Confirm.
    $description = 'Performing the operation "Clear" on target "PSConfEU Sessionize cache".'
    if ($PSCmdlet.ShouldProcess($description, 'Are you sure? Fred has more things to share.', 'Clear the PSConfEU cache')) {
        $script:PSConfEUCache.Clear()
    }
}
