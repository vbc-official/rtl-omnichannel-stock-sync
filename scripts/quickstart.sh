#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="209"
SKILL_SLUG="rtl-omnichannel-stock-sync"
REPO_URL="https://github.com/vbc-official/rtl-omnichannel-stock-sync.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Danh sách kênh bán & Gian hàng" "Số lượng cửa hàng POS, Website (Shopify/WooCommerce/Haravan...) và các gian hàng trên Shopee, TikTok, Lazada."
  printf '  - %s: %s\n' "Hệ thống trung tâm (Hub/OMS)" "Phần mềm quản lý bán hàng đa kênh (KiotViet, Sapo, Nhanh, Haravan, Pancake, Odoo...) đóng vai trò kho tổng."
  printf '  - %s: %s\n' "Bảng ánh xạ (Mapping) SKU" "Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên hệ thống trung tâm và ID/SKU sản phẩm trên từng sàn."
  printf '  - %s: %s\n' "Chính sách tồn kho đệm" "Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ phân bổ tồn kho khi hàng sắp hết."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT)."
  printf '%s\n' "2. [ ] Bảng đối chiếu Mapping 100% SKU đơn lẻ và SKU Combo trên tất cả các kênh."
  printf '%s\n' "3. [ ] Bảng cấu hình ngưỡng Buffer Stock và quy tắc tính Tồn kho khả dụng (ATP)."
  printf '%s\n' "4. [ ] Checklist kiểm tra lỗi đồng bộ hàng ngày và quy trình xử lý trước giờ Flash Sale."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Xác định Hệ thống Nguồn chuẩn (Single Source of Truth)"
  printf '   - %s\n' "Chọn một hệ thống trung tâm duy nhất (OMS/ERP hoặc POS trung tâm) làm nơi lưu giữ số tồn kho chuẩn; tắt tính năng tự trừ kho độc lập không đồng bộ của từng kênh."
  printf '   - %s\n' "Quy định mọi giao dịch nhập hàng, trả hàng, điều chuyển, kiểm kê đều phải thực hiện tại hệ thống trung tâm."
  printf '%s\n' "2. Chuẩn hóa ánh xạ (Mapping) SKU đa kênh và Combo"
  printf '   - %s\n' "Rà soát và liên kết 100% sản phẩm/biến thể trên các sàn TMĐT và Website về đúng mã SKU chuẩn tại hệ thống trung tâm."
  printf '   - %s\n' "Cấu hình quy tắc tách thành phần cho các sản phẩm bán theo Combo/Set (ví dụ bán 1 Combo A tự động trừ 1 SKU X và 2 SKU Y)."
  printf '%s\n' "3. Thiết lập công thức Tồn kho Khả dụng (ATP) và Buffer Stock"
  printf '   - %s\n' "Tính Tồn khả dụng (ATP) = Tồn thực tế trên kệ - Tồn đang giữ cho đơn chưa xuất - Hàng lỗi/cận date khóa bán."
  printf '   - %s\n' "Cài đặt Tồn kho đệm (Buffer Stock, ví dụ 2-5 sản phẩm): khi ATP <= Buffer Stock, hệ thống tự động đẩy số tồn về 0 trên các sàn TMĐT để ưu tiên giữ hàng cho đơn đang xử lý hoặc cửa hàng POS."
  printf '%s\n' "4. Cấu hình cơ chế đồng bộ tự động và xử lý trễ API"
  printf '   - %s\n' "Kích hoạt đồng bộ tự động theo sự kiện (Webhook/Real-time) khi có đơn hàng mới phát sinh hoặc hủy đơn từ bất kỳ kênh nào."
  printf '   - %s\n' "Thiết lập tác vụ đối soát đồng bộ lại toàn bộ (Full Sync) định kỳ mỗi 15-30 phút hoặc ban đêm để vá các gói tin API bị rớt mạng."
  printf '%s\n' "5. Giám sát lỗi đồng bộ và vận hành hàng ngày"
  printf '   - %s\n' "Theo dõi hàng ngày danh sách 'Sản phẩm chưa mapping' (khi marketing đăng sản phẩm mới lên sàn) và danh sách 'Đơn lỗi trừ kho'."
  printf '   - %s\n' "Tạm tắt hoặc tăng Buffer Stock trước các khung giờ Flash Sale lớn để tránh nghẽn API sàn gây âm kho hàng loạt."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Tồn kho khả dụng đẩy lên kênh bán (Sync Qty) = MAX(0, Tồn vật lý - Tồn đã đặt giữ chỗ - Tồn lỗi/hỏng - Buffer Stock)."
  printf '  * %s\n' "Tồn kho Combo = MIN(FLOOR(Tồn khả dụng thành phần i / Định mức thành phần i trong Combo)) với mọi thành phần i."
  printf '  * %s\n' "Quy tắc ưu tiên: Khi tồn kho thực tế xuống dưới mức Buffer Stock, chỉ giữ lại hiển thị tại 1 kênh có biên lợi nhuận cao nhất hoặc tắt hoàn toàn trên sàn TMĐT để tránh phạt hủy đơn."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
