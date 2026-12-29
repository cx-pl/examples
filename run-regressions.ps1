param(
    [string] $Cxc = 'cxc',
    [string] $CxCoreDir = (Join-Path $PSScriptRoot '..\cxcore'),
    [string] $CMake = 'cmake'
)

$ErrorActionPreference = 'Stop'
$examplesRoot = (Resolve-Path $PSScriptRoot).Path
$cxCorePath = (Resolve-Path $CxCoreDir).Path
$cases = @(
    @{ Source = '00-hello-world\HelloWorld.cx'; Module = 'HelloWorld'; Arguments = @('first', 'beta'); Output = 'Hello world!' },
    @{ Source = '01-classes\Classes.cx'; Module = 'Classes'; Arguments = @(); Output = '' },
    @{ Source = '02-enums-and-switch\EnumsAndSwitch.cx'; Module = 'EnumsAndSwitch'; Arguments = @(); Output = 'enum pass' },
    @{ Source = '03-arrays-and-loops\ArraysAndLoops.cx'; Module = 'ArraysAndLoops'; Arguments = @(); Output = 'arrays pass' },
    @{ Source = '04-properties\Properties.cx'; Module = 'Properties'; Arguments = @(); Output = 'properties pass' },
    @{ Source = '05-expressions\Expressions.cx'; Module = 'Expressions'; Arguments = @(); Output = 'expressions pass' },
    @{ Source = '06-generics\Generics.cx'; Module = 'Generics'; Arguments = @(); Output = 'generics pass' },
    @{ Source = '11-coroutines\Coroutines.cx'; Module = 'Coroutines'; Arguments = @(); Output = 'coroutines pass' },
    @{ Source = '12-dependency-injection\DependencyInjection.cxproj'; Module = 'DependencyInjection'; Arguments = @(); Output = @('unit one: CX DI sample at 09:00 uses repository one', 'repository one disposed', 'unit two: CX DI sample at 09:00 uses repository two', 'repository two disposed') -join "`n" }
)

$originalPath = $env:PATH
try {
    if (Test-Path -LiteralPath $CMake -PathType Leaf) {
        $env:PATH = "$(Split-Path -Parent (Resolve-Path $CMake).Path);$env:PATH"
    }

    foreach ($case in $cases) {
        $sourcePath = Join-Path $examplesRoot $case.Source
        $compilerArguments = @(
            '--compile', '--cxcore-dir', $cxCorePath, '--verbosity', 'quiet', $sourcePath
        )

        if ($Cxc.EndsWith('.dll', [StringComparison]::OrdinalIgnoreCase)) {
            & dotnet $Cxc @compilerArguments
        }
        else {
            & $Cxc @compilerArguments
        }
        if ($LASTEXITCODE -ne 0) {
            throw "Compilation failed for $($case.Source) (exit $LASTEXITCODE)."
        }

        $binaryDirectory = Join-Path (Split-Path -Parent $sourcePath) '.bin'
        $executable = Get-ChildItem -LiteralPath $binaryDirectory -Filter "$($case.Module).exe" -File -Recurse |
            Select-Object -First 1
        if ($null -eq $executable) {
            throw "Native executable was not created for $($case.Module)."
        }

        $programArguments = @($case.Arguments)
        $actualOutput = (& $executable.FullName @programArguments |
            ForEach-Object { "$_" } |
            Where-Object { $_ -ne '' }) -join "`n"
        $exitCode = $LASTEXITCODE
        if ($exitCode -ne 0 -or $actualOutput.Trim() -ne $case.Output) {
            throw "$($case.Module) failed: exit=$exitCode output='$($actualOutput.Trim())'."
        }
        Write-Output "PASS $($case.Module)"
    }
}
finally {
    $env:PATH = $originalPath
}
