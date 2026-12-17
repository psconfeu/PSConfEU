function Clear-PSConfEUCache {
    <#
    .SYNOPSIS
        Clears cached Sessionize responses.

    .DESCRIPTION
        Removes cached PSConfEU data so the next command retrieves fresh data.

    .EXAMPLE
        Clear-PSConfEUCache

        Clears all cached Sessionize data.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param ()

    if ($PSCmdlet.ShouldProcess('PSConfEU Sessionize cache', 'Clear')) {
        $script:PSConfEUCache.Clear()
    }
}
