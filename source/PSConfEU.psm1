# Used only when the module is imported straight from the source directory during
# development. The build (ModuleBuilder) replaces this file with one that contains every
# function, with the Private directory first.
$Private = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue)
$Public = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public') -Filter '*.ps1' -ErrorAction SilentlyContinue)

foreach ($import in @($Private + $Public)) {
    . $import.FullName
}

Export-ModuleMember -Function $Public.BaseName
