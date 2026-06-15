$files = Get-ChildItem -Path d:\Now\mahmoud_delivery_advanced_features\lib -Filter *.dart -Recurse
foreach ($f in $files) {
    $content = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    if ($content.Contains("ريال") -or $content.Contains("ر.س")) {
        $content = $content.Replace("ريال", "جنيه").Replace("ر.س", "جنيه")
        [System.IO.File]::WriteAllText($f.FullName, $content, [System.Text.Encoding]::UTF8)
    }
}
