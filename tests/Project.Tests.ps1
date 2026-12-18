BeforeDiscovery {
    $script:ModuleName = 'PSConfEU'
    $ModuleBase = (Get-Module -Name $ModuleName -ListAvailable).ModuleBase
    $commands = Get-Command -Module $ModuleName -CommandType Cmdlet, Function
}
Describe 'PSScriptAnalyzer' -Tag Build, ScriptAnalyzer {
    BeforeDiscovery {
        $repositoryRoot = Split-Path -Path $PSScriptRoot -Parent
        $scripts = Get-ChildItem -Path (Join-Path $repositoryRoot 'source') -Include *.ps1, *.psm1, *.psd1 -Recurse |
            ForEach-Object { @{ Name = $_.Name; Path = $_.FullName; Settings = Join-Path $repositoryRoot 'PSScriptAnalyzerSettings.psd1' } }
    }

    It '<Name> should follow the Script Analyzer rules' -ForEach $scripts {
        $failures = @(Invoke-ScriptAnalyzer -Path $Path -Settings $Settings)
        $because = ($failures | ForEach-Object { 'line {0}: {1} {2}' -f $_.Line, $_.RuleName, $_.Message }) -join '; '

        $failures | Should -HaveCount 0 -Because $because
    }
}
Describe 'Testing help for <_.Name>' -Tag Help -ForEach $commands {

    BeforeDiscovery {
        # -ForEach is evaluated during discovery, so the examples have to exist here too.
        $Help = Get-Help $PsItem.Name -ErrorAction SilentlyContinue
        # Get-Help lists every parameter except the common ones.
        $Parameters = @($Help.parameters.parameter | Where-Object { $_ -and $_.name -notin 'Confirm', 'WhatIf' })
    }

    BeforeAll {
        $Help = Get-Help $PsItem.Name -ErrorAction SilentlyContinue
    }

    Context 'General help' {
        It 'Synopsis should not be auto-generated or empty' {
            $Because = 'We are good citizens and write good help'
            $Help.Synopsis | Should -Not -BeLike 'Short description*' -Because $Because
            $Help.Synopsis[0] | Should -Not -Match '\n' -Because $Because
        }
        It 'Description should not be auto-generated or empty' {
            $Because = 'We are good citizens and write good help'
            $Help.Description | Should -Not -BeLike '*Long description*' -Because $Because
            $Help.Description | Should -Not -BeNullOrEmpty -Because $Because
        }
    }

    Context 'Examples help' {
        It 'There should be more than one example' {
            $Because = 'Most commands should have more than one example to explain and we are good citizens and write good help'
            $Help.Examples.example.Count | Should -BeGreaterThan 1 -Because $Because
        }

        It 'There should be code for <_.title>' -ForEach $Help.Examples.Example {
            $Because = 'All examples should have code otherwise what is the point? and we are good citizens and write good help'
            $PsItem.Code | Should -Not -BeNullOrEmpty -Because $Because
            $PsItem.Code | Should -Not -BeLike '*An example*' -Because $Because
        }
        It 'There should be remarks for <_.title>' -ForEach $Help.Examples.Example {
            $Because = 'All examples should have explanations otherwise what is the point? and we are good citizens and write good help'
            $PsItem.remarks[0] | Should -Not -Be '@{Text=}' -Because $Because
        }
    }

    # A command without parameters has nothing to check, and Pester 6 rejects an empty -ForEach.
    if ($Parameters) {
        Context 'Parameters help' {
            It 'Parameter <_.name> should have help' -ForEach $Parameters {
                $Because = 'Every parameter should have help and we are good citizens and write good help'
                $_.description.Text | Should -Not -BeNullOrEmpty -Because $Because
                $_.description.Text | Should -Not -Be 'Parameter description' -Because $Because
            }
        }
    }
}
