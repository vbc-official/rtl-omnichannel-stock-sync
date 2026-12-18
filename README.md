# Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT

> **Nhóm chuyên môn:** Bán lẻ, POS, Kho vận & Chuỗi cung ứng | **Kho độc lập:** `vbc-official/rtl-omnichannel-stock-sync` | **Giấy phép:** MIT

Thiết lập kiến trúc đồng bộ tồn kho thời gian thực (Real-time Inventory Sync) giữa cửa hàng vật lý (POS), Website và các sàn TMĐT (Shopee, TikTok Shop, Lazada) nhằm loại bỏ tình trạng bán quá tồn (Overselling).

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Bán cùng một kho hàng trên nhiều kênh (POS, Web, Shopee, TikTok Shop) và thường xuyên bị khách đặt trùng dẫn đến phải hủy đơn chịu phạt điểm sao quả tạ.
- Phải chia nhỏ tồn kho thủ công ra từng kênh gây lãng phí hàng hóa (kênh này hết hàng trong khi kênh kia tồn ế).
- Mỗi khi nhập hàng hoặc bán tại quầy POS, nhân viên phải lên từng sàn cập nhật lại số lượng bằng tay rất tốn thời gian và dễ sai sót.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `rtl-omnichannel-stock-sync` để thực hiện: Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Quy định về chỉ số Tỷ lệ hủy đơn do lỗi người bán (Non-Fulfillment Rate - NFR) và Điểm phạt của các sàn TMĐT tại Việt Nam.
- Nguyên lý Quản trị Tồn kho Tập trung (Single Source of Truth - SSOT) và Tồn kho Khả dụng (Available-to-Promise - ATP).
- Quy định về giao kết hợp đồng điện tử và trách nhiệm cung ứng hàng hóa theo Nghị định 52/2013/NĐ-CP (sửa đổi bởi Nghị định 85/2021/NĐ-CP).

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách kênh bán & Gian hàng** | Số lượng cửa hàng POS, Website (Shopify/WooCommerce/Haravan...) và các gian hàng trên Shopee, TikTok, Lazada. |
| **Hệ thống trung tâm (Hub/OMS)** | Phần mềm quản lý bán hàng đa kênh (KiotViet, Sapo, Nhanh, Haravan, Pancake, Odoo...) đóng vai trò kho tổng. |
| **Bảng ánh xạ (Mapping) SKU** | Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên hệ thống trung tâm và ID/SKU sản phẩm trên từng sàn. |
| **Chính sách tồn kho đệm** | Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ phân bổ tồn kho khi hàng sắp hết. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Danh sách kênh bán & Gian hàng": "<Số lượng cửa hàng POS, Website (Shopify/WooComme>",
  "Hệ thống trung tâm (Hub/OMS)": "<Phần mềm quản lý bán hàng đa kênh (KiotViet, Sap>",
  "Bảng ánh xạ (Mapping) SKU": "<Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên >",
  "Chính sách tồn kho đệm": "<Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Xác định Hệ thống Nguồn chuẩn (Single Source of Truth)
  - Chọn một hệ thống trung tâm duy nhất (OMS/ERP hoặc POS trung tâm) làm nơi lưu giữ số tồn kho chuẩn; tắt tính năng tự trừ kho độc lập không đồng bộ của từng kênh.
  - Quy định mọi giao dịch nhập hàng, trả hàng, điều chuyển, kiểm kê đều phải thực hiện tại hệ thống trung tâm.

### Bước 2: Chuẩn hóa ánh xạ (Mapping) SKU đa kênh và Combo
  - Rà soát và liên kết 100% sản phẩm/biến thể trên các sàn TMĐT và Website về đúng mã SKU chuẩn tại hệ thống trung tâm.
  - Cấu hình quy tắc tách thành phần cho các sản phẩm bán theo Combo/Set (ví dụ bán 1 Combo A tự động trừ 1 SKU X và 2 SKU Y).

### Bước 3: Thiết lập công thức Tồn kho Khả dụng (ATP) và Buffer Stock
  - Tính Tồn khả dụng (ATP) = Tồn thực tế trên kệ - Tồn đang giữ cho đơn chưa xuất - Hàng lỗi/cận date khóa bán.
  - Cài đặt Tồn kho đệm (Buffer Stock, ví dụ 2-5 sản phẩm): khi ATP <= Buffer Stock, hệ thống tự động đẩy số tồn về 0 trên các sàn TMĐT để ưu tiên giữ hàng cho đơn đang xử lý hoặc cửa hàng POS.

### Bước 4: Cấu hình cơ chế đồng bộ tự động và xử lý trễ API
  - Kích hoạt đồng bộ tự động theo sự kiện (Webhook/Real-time) khi có đơn hàng mới phát sinh hoặc hủy đơn từ bất kỳ kênh nào.
  - Thiết lập tác vụ đối soát đồng bộ lại toàn bộ (Full Sync) định kỳ mỗi 15-30 phút hoặc ban đêm để vá các gói tin API bị rớt mạng.

### Bước 5: Giám sát lỗi đồng bộ và vận hành hàng ngày
  - Theo dõi hàng ngày danh sách 'Sản phẩm chưa mapping' (khi marketing đăng sản phẩm mới lên sàn) và danh sách 'Đơn lỗi trừ kho'.
  - Tạm tắt hoặc tăng Buffer Stock trước các khung giờ Flash Sale lớn để tránh nghẽn API sàn gây âm kho hàng loạt.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Tồn kho khả dụng đẩy lên kênh bán (Sync Qty) = MAX(0, Tồn vật lý - Tồn đã đặt giữ chỗ - Tồn lỗi/hỏng - Buffer Stock).
- Tồn kho Combo = MIN(FLOOR(Tồn khả dụng thành phần i / Định mức thành phần i trong Combo)) với mọi thành phần i.
- Quy tắc ưu tiên: Khi tồn kho thực tế xuống dưới mức Buffer Stock, chỉ giữ lại hiển thị tại 1 kênh có biên lợi nhuận cao nhất hoặc tắt hoàn toàn trên sàn TMĐT để tránh phạt hủy đơn.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Marketing tự tạo sản phẩm mới hoặc chương trình Combo mới trên sàn TMĐT nhưng quên báo bộ phận kho mapping SKU vào phần mềm trung tâm.
- [!] Vừa bật đồng bộ tự động từ OMS vừa chạy tool kéo đơn/đẩy tồn của bên thứ ba khác gây xung đột ghi đè số liệu tồn kho.
- [!] Không tách phần tồn kho hàng trưng bày/hàng lỗi tại cửa hàng POS ra khỏi tồn kho khả dụng bán online dẫn đến nhận đơn nhưng không có hàng nguyên vẹn để giao.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT).
- [ ] Bảng đối chiếu Mapping 100% SKU đơn lẻ và SKU Combo trên tất cả các kênh.
- [ ] Bảng cấu hình ngưỡng Buffer Stock và quy tắc tính Tồn kho khả dụng (ATP).
- [ ] Checklist kiểm tra lỗi đồng bộ hàng ngày và quy trình xử lý trước giờ Flash Sale.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/rtl-omnichannel-stock-sync.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\rtl-omnichannel-stock-sync` (Windows) hoặc `~/.gemini/config/plugins/rtl-omnichannel-stock-sync` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/rtl-omnichannel-stock-sync/` vào `.agents/skills/rtl-omnichannel-stock-sync` hoặc `.claude/skills/rtl-omnichannel-stock-sync`.

### Cấu trúc tệp trong Repository
```text
rtl-omnichannel-stock-sync/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/rtl-omnichannel-stock-sync/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
