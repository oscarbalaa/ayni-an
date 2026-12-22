# Actualiza índices y campos de los .docx indicados y exporta cada uno a PDF. Requiere Microsoft Word.
#   powershell -File scripts\equipo\word-a-pdf.ps1 docs\informe\salida\informe.docx [otro.docx ...]
param([Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Archivos)
$ErrorActionPreference = 'Stop'
$word = New-Object -ComObject Word.Application
$word.DisplayAlerts = 0
try {
    foreach ($a in $Archivos) {
        $ruta = (Resolve-Path -LiteralPath $a).Path
        $doc = $word.Documents.Open($ruta, $false, $false)
        $doc.Repaginate()
        # Dos veces: el índice puede ocupar más páginas y mover los números
        1..2 | ForEach-Object { foreach ($t in $doc.TablesOfContents) { $t.Update(); $t.Range.ParagraphFormat.LineSpacingRule = 0 }; [void]$doc.Fields.Update() }
        $paginas = $doc.ComputeStatistics(2)
        $doc.Save()
        $doc.ExportAsFixedFormat(($ruta -replace '\.docx$', '.pdf'), 17, $false, 0, 0, 1, 1, 0, $true, $true, 1)
        $doc.Close(0)
        "$(Split-Path $ruta -Leaf): $paginas páginas"
    }
}
finally { if ($word.Documents.Count -eq 0) { $word.Quit() } }
