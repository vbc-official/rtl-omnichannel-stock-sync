<#
.SYNOPSIS
PowerShell runner for standalone skill repository rtl-omnichannel-stock-sync.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/rtl-omnichannel-stock-sync'
)

$ErrorActionPreference = 'Stop'
$SkillId = '209'
$SkillSlug = 'rtl-omnichannel-stock-sync'
$RepoUrl = 'https://github.com/vbc-official/rtl-omnichannel-stock-sync.git'

$RequiredInputs = @(
    @{ Field = 'Danh sách kênh bán & Gian hàng'; Detail = 'Số lượng cửa hàng POS, Website (Shopify/WooCommerce/Haravan...) và các gian hàng trên Shopee, TikTok, Lazada.' },
    @{ Field = 'Hệ thống trung tâm (Hub/OMS)'; Detail = 'Phần mềm quản lý bán hàng đa kênh (KiotViet, Sapo, Nhanh, Haravan, Pancake, Odoo...) đóng vai trò kho tổng.' },
    @{ Field = 'Bảng ánh xạ (Mapping) SKU'; Detail = 'Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên hệ thống trung tâm và ID/SKU sản phẩm trên từng sàn.' },
    @{ Field = 'Chính sách tồn kho đệm'; Detail = 'Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ phân bổ tồn kho khi hàng sắp hết.' }
)
$Checklist = @(
    'Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT).',
    'Bảng đối chiếu Mapping 100% SKU đơn lẻ và SKU Combo trên tất cả các kênh.',
    'Bảng cấu hình ngưỡng Buffer Stock và quy tắc tính Tồn kho khả dụng (ATP).',
    'Checklist kiểm tra lỗi đồng bộ hàng ngày và quy trình xử lý trước giờ Flash Sale.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT'
            Category = 'Bán lẻ, POS, Kho vận & Chuỗi cung ứng'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
