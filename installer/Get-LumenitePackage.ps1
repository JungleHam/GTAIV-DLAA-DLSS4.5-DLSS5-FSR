param([Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$spec=(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'versions.json') -Raw | ConvertFrom-Json).components.lumenitefx
if($spec.commit -notmatch '^[a-f0-9]{40}$' -or @($spec.sha256.PSObject.Properties).Count -ne 13){throw 'Incomplete LumeniteFX manifest.'}
$stage=Join-Path ([IO.Path]::GetDirectoryName($Destination)) ([guid]::NewGuid().ToString('N'))
try {
    foreach($item in $spec.sha256.PSObject.Properties){
        $rel=$item.Name
        if($rel -cnotmatch '^(Shaders/(include/)?lumenite_\w+\.fxh?|Textures/lumenite_bluenoise256\.png)$'){throw "Invalid LumeniteFX path $rel"}
        $file=Join-Path $stage $rel
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
        $uri="https://raw.githubusercontent.com/lumenitefx/LumeniteFX/$($spec.commit)/$rel"
        Invoke-WebRequest -Uri $uri -OutFile $file -UseBasicParsing -TimeoutSec 45
        if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $item.Value){throw "LumeniteFX SHA256 mismatch for $rel"}
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stage,$Destination)
    return (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
} finally {
    if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}
}
