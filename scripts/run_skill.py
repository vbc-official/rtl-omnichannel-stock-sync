#!/usr/bin/env python3
"""Python runner and input validator for rtl-omnichannel-stock-sync."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "209",
  "slug": "rtl-omnichannel-stock-sync",
  "title": "Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT",
  "description": "Thiết lập kiến trúc đồng bộ tồn kho thời gian thực (Real-time Inventory Sync) giữa cửa hàng vật lý (POS), Website và các sàn TMĐT (Shopee, TikTok Shop, Lazada) nhằm loại bỏ tình trạng bán quá tồn (Overselling).",
  "category": "Bán lẻ, POS, Kho vận & Chuỗi cung ứng",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách kênh bán & Gian hàng",
      "detail": "Số lượng cửa hàng POS, Website (Shopify/WooCommerce/Haravan...) và các gian hàng trên Shopee, TikTok, Lazada."
    },
    {
      "field": "Hệ thống trung tâm (Hub/OMS)",
      "detail": "Phần mềm quản lý bán hàng đa kênh (KiotViet, Sapo, Nhanh, Haravan, Pancake, Odoo...) đóng vai trò kho tổng."
    },
    {
      "field": "Bảng ánh xạ (Mapping) SKU",
      "detail": "Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên hệ thống trung tâm và ID/SKU sản phẩm trên từng sàn."
    },
    {
      "field": "Chính sách tồn kho đệm",
      "detail": "Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ phân bổ tồn kho khi hàng sắp hết."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Xác định Hệ thống Nguồn chuẩn (Single Source of Truth)",
      "actions": [
        "Chọn một hệ thống trung tâm duy nhất (OMS/ERP hoặc POS trung tâm) làm nơi lưu giữ số tồn kho chuẩn; tắt tính năng tự trừ kho độc lập không đồng bộ của từng kênh.",
        "Quy định mọi giao dịch nhập hàng, trả hàng, điều chuyển, kiểm kê đều phải thực hiện tại hệ thống trung tâm."
      ]
    },
    {
      "stepTitle": "Chuẩn hóa ánh xạ (Mapping) SKU đa kênh và Combo",
      "actions": [
        "Rà soát và liên kết 100% sản phẩm/biến thể trên các sàn TMĐT và Website về đúng mã SKU chuẩn tại hệ thống trung tâm.",
        "Cấu hình quy tắc tách thành phần cho các sản phẩm bán theo Combo/Set (ví dụ bán 1 Combo A tự động trừ 1 SKU X và 2 SKU Y)."
      ]
    },
    {
      "stepTitle": "Thiết lập công thức Tồn kho Khả dụng (ATP) và Buffer Stock",
      "actions": [
        "Tính Tồn khả dụng (ATP) = Tồn thực tế trên kệ - Tồn đang giữ cho đơn chưa xuất - Hàng lỗi/cận date khóa bán.",
        "Cài đặt Tồn kho đệm (Buffer Stock, ví dụ 2-5 sản phẩm): khi ATP <= Buffer Stock, hệ thống tự động đẩy số tồn về 0 trên các sàn TMĐT để ưu tiên giữ hàng cho đơn đang xử lý hoặc cửa hàng POS."
      ]
    },
    {
      "stepTitle": "Cấu hình cơ chế đồng bộ tự động và xử lý trễ API",
      "actions": [
        "Kích hoạt đồng bộ tự động theo sự kiện (Webhook/Real-time) khi có đơn hàng mới phát sinh hoặc hủy đơn từ bất kỳ kênh nào.",
        "Thiết lập tác vụ đối soát đồng bộ lại toàn bộ (Full Sync) định kỳ mỗi 15-30 phút hoặc ban đêm để vá các gói tin API bị rớt mạng."
      ]
    },
    {
      "stepTitle": "Giám sát lỗi đồng bộ và vận hành hàng ngày",
      "actions": [
        "Theo dõi hàng ngày danh sách 'Sản phẩm chưa mapping' (khi marketing đăng sản phẩm mới lên sàn) và danh sách 'Đơn lỗi trừ kho'.",
        "Tạm tắt hoặc tăng Buffer Stock trước các khung giờ Flash Sale lớn để tránh nghẽn API sàn gây âm kho hàng loạt."
      ]
    }
  ],
  "rules": [
    "Tồn kho khả dụng đẩy lên kênh bán (Sync Qty) = MAX(0, Tồn vật lý - Tồn đã đặt giữ chỗ - Tồn lỗi/hỏng - Buffer Stock).",
    "Tồn kho Combo = MIN(FLOOR(Tồn khả dụng thành phần i / Định mức thành phần i trong Combo)) với mọi thành phần i.",
    "Quy tắc ưu tiên: Khi tồn kho thực tế xuống dưới mức Buffer Stock, chỉ giữ lại hiển thị tại 1 kênh có biên lợi nhuận cao nhất hoặc tắt hoàn toàn trên sàn TMĐT để tránh phạt hủy đơn."
  ],
  "pitfalls": [
    "Marketing tự tạo sản phẩm mới hoặc chương trình Combo mới trên sàn TMĐT nhưng quên báo bộ phận kho mapping SKU vào phần mềm trung tâm.",
    "Vừa bật đồng bộ tự động từ OMS vừa chạy tool kéo đơn/đẩy tồn của bên thứ ba khác gây xung đột ghi đè số liệu tồn kho.",
    "Không tách phần tồn kho hàng trưng bày/hàng lỗi tại cửa hàng POS ra khỏi tồn kho khả dụng bán online dẫn đến nhận đơn nhưng không có hàng nguyên vẹn để giao."
  ],
  "checklist": [
    "Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT).",
    "Bảng đối chiếu Mapping 100% SKU đơn lẻ và SKU Combo trên tất cả các kênh.",
    "Bảng cấu hình ngưỡng Buffer Stock và quy tắc tính Tồn kho khả dụng (ATP).",
    "Checklist kiểm tra lỗi đồng bộ hàng ngày và quy trình xử lý trước giờ Flash Sale."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
