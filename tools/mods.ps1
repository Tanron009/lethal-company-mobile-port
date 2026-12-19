param([string]$mode='pc', [string]$auto='')   # -auto "mod": flips one mod without the menu
$ErrorActionPreference='Stop'
$base = Split-Path -Parent $PSScriptRoot
$plug = 'C:\Program Files (x86)\Steam\steamapps\common\Lethal Company\BepInEx\plugins'
$back = Join-Path $base 'mods_backup'
$apk  = Join-Path $base 'LethalCompany.apk'
$mods = @(@('men_stalker','Stalker'),@('SnatchinBracken','Bracken that drags you'),@('SkinwalkersCompat','Monsters copy voices'),@('CoilHeadStare','Coil-head stare'),@('Monster_Plushies','Monster plushies'))

function Find-Entry($fs) {   # where lcmods.txt sits inside the apk
  $br = New-Object IO.BinaryReader($fs)
  $n=[Math]::Min(70000,$fs.Length); $fs.Position=$fs.Length-$n; $b=$br.ReadBytes($n)
  $i=$n-22; while($i -ge 0 -and [BitConverter]::ToUInt32($b,$i) -ne 0x06054b50){$i--}
  if($i -lt 0){throw 'not an app file'}
  $cnt=[BitConverter]::ToUInt16($b,$i+10); $sz=[BitConverter]::ToUInt32($b,$i+12); $off=[BitConverter]::ToUInt32($b,$i+16)
  $fs.Position=$off; $c=$br.ReadBytes($sz); $p=0
  for($k=0;$k -lt $cnt;$k++){
    $nl=[BitConverter]::ToUInt16($c,$p+28); $xl=[BitConverter]::ToUInt16($c,$p+30); $cl=[BitConverter]::ToUInt16($c,$p+32)
    if([Text.Encoding]::ASCII.GetString($c,$p+46,$nl) -eq 'assets/lcmods.txt'){
      if([BitConverter]::ToUInt16($c,$p+10) -ne 0){throw 'mod list is compressed'}
      $l=[BitConverter]::ToUInt32($c,$p+42); $size=[BitConverter]::ToUInt32($c,$p+24)
      $fs.Position=$l+26; $a=$br.ReadUInt16(); $x=$br.ReadUInt16()
      return @{cd=$off+$p; local=$l; data=$l+30+$a+$x; size=$size}
    }
    $p+=46+$nl+$xl+$cl
  }
  throw 'this app has no mod list'
}
function Read-Apk {
  $fs=[IO.File]::OpenRead($apk)
  try { $e=Find-Entry $fs; $fs.Position=$e.data; $b=New-Object byte[] $e.size; [void]$fs.Read($b,0,$e.size); [Text.Encoding]::ASCII.GetString($b) } finally { $fs.Close() }
}
function Get-Crc([byte[]]$b) { [uint32]$c=4294967295; foreach($x in $b){ $c=$c -bxor $x; for($i=0;$i -lt 8;$i++){ if($c -band 1){$c=($c -shr 1) -bxor 3988292384}else{$c=$c -shr 1} } }; $c -bxor 4294967295 }
function Set-Apk([hashtable]$want) {
  $tmp="$apk.tmp"; Copy-Item $apk $tmp -Force
  $fs=[IO.File]::Open($tmp,'Open','ReadWrite')
  try {
    $e=Find-Entry $fs; $fs.Position=$e.data; $b=New-Object byte[] $e.size; [void]$fs.Read($b,0,$e.size); $t=[Text.Encoding]::ASCII.GetString($b)
    foreach($k in $want.Keys){ $t=$t -replace "(?m)^$k=[01]","$k=$(if($want[$k]){1}else{0})" }
    $b=[Text.Encoding]::ASCII.GetBytes($t); $fs.Position=$e.data; $fs.Write($b,0,$b.Length)
    $crc=[BitConverter]::GetBytes([uint32](Get-Crc $b)); $fs.Position=$e.local+14; $fs.Write($crc,0,4); $fs.Position=$e.cd+16; $fs.Write($crc,0,4)
  } finally { $fs.Close() }
  $j=Get-Command java -ErrorAction SilentlyContinue
  if(-not $j){ Remove-Item $tmp; throw 'Java is missing, it is needed to make the app' }
  & $j.Source -jar (Join-Path $PSScriptRoot 'apksigner.jar') sign --ks (Join-Path $PSScriptRoot 'debug.keystore') --ks-pass pass:android --v4-signing-enabled false $tmp
  if($LASTEXITCODE -ne 0){ Remove-Item $tmp; throw 'signing failed, your app file was not changed' }
  Move-Item $tmp $apk -Force
}
function Get-State { if($mode -eq 'pc'){ $s=@{}; foreach($m in $mods){$s[$m[0]]=Test-Path (Join-Path $plug $m[0])}; $s } else { $t=Read-Apk; $s=@{}; foreach($m in $mods){$s[$m[0]]=$t -match "$($m[0])=1"}; $s } }
function Set-State([hashtable]$want) {
  if($mode -ne 'pc'){ Write-Host "`n  Making the new app, wait about half a minute..."; Set-Apk $want; return "Done. New app: $apk - send it to her." }
  if(Get-Process 'Lethal Company' -ErrorAction SilentlyContinue){ throw 'Close Lethal Company first.' }
  foreach($k in $want.Keys){ $d=Join-Path $plug $k
    if($want[$k]){ if(-not (Test-Path $d)){ Copy-Item (Join-Path $back $k) $d -Recurse } }
    elseif(Test-Path $d){ if(-not (Test-Path (Join-Path $back $k))){throw "no backup of $k"}; Remove-Item $d -Recurse -Force } }
  'Done on this PC. Do the same in APP MODS, or she cannot join.'
}
if($auto){ $s=Get-State; Set-State @{$auto=(-not $s[$auto])}; $s=Get-State; $mods | ForEach-Object { "$($_[0])=$($s[$_[0]])" }; exit }
$sel=0; $msg=''
while($true){
  try { $s=Get-State } catch { Write-Host "Problem: $_"; [void][Console]::ReadKey($true); exit }
  Clear-Host
  Write-Host "`n  $(if($mode -eq 'pc'){'MODS ON THIS PC'}else{'MODS IN HER APP'})`n  Arrows = choose, Enter = delete / restore, Esc = close`n"
  for($i=0;$i -le $mods.Count;$i++){
    $line = if($i -lt $mods.Count){ '{0,-26}{1}' -f $mods[$i][1], $(if($s[$mods[$i][0]]){'installed'}else{'DELETED'}) } else { 'Restore all mods' }
    if($i -eq $sel){ Write-Host "  > $line " -ForegroundColor Black -BackgroundColor White } else { Write-Host "    $line" }
  }
  Write-Host "`n  $msg"
  $k=[Console]::ReadKey($true).Key
  if($k -eq 'UpArrow'){$sel=($sel+$mods.Count)%($mods.Count+1)} elseif($k -eq 'DownArrow'){$sel=($sel+1)%($mods.Count+1)} elseif($k -eq 'Escape'){exit}
  elseif($k -eq 'Enter'){
    $w=@{}; if($sel -lt $mods.Count){$w[$mods[$sel][0]]=-not $s[$mods[$sel][0]]}else{foreach($m in $mods){$w[$m[0]]=$true}}
    try{$msg=Set-State $w}catch{$msg="Problem: $_"}
  }
}
