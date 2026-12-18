---
name: rtl-omnichannel-stock-sync
description: >-
  Kích hoạt khi: Bán cùng một kho hàng trên nhiều kênh (POS, Web, Shopee, TikTok Shop) và thường xuyên bị khách đặt trùng dẫn đến phải hủy đơn chịu phạt điểm sao quả tạ. Thiết lập kiến trúc đồng bộ tồn kho thời gian thực (Real-time Inventory Sync) giữa cửa hàng vật lý (POS), Website và các sàn TMĐT (Shopee, TikTok Shop, Lazada) nhằm loại bỏ tình trạng bán quá tồn (Overselling). Đầu ra: Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT).
---

# Đồng bộ tồn kho đa kênh giữa Cửa hàng POS, Website và Sàn TMĐT

> **Nhóm chuyên môn:** Bán lẻ, POS, Kho vận & Chuỗi cung ứng | **Repository:** `vbc-official/rtl-omnichannel-stock-sync`

## 1. Khi nào kích hoạt
- Bán cùng một kho hàng trên nhiều kênh (POS, Web, Shopee, TikTok Shop) và thường xuyên bị khách đặt trùng dẫn đến phải hủy đơn chịu phạt điểm sao quả tạ.
- Phải chia nhỏ tồn kho thủ công ra từng kênh gây lãng phí hàng hóa (kênh này hết hàng trong khi kênh kia tồn ế).
- Mỗi khi nhập hàng hoặc bán tại quầy POS, nhân viên phải lên từng sàn cập nhật lại số lượng bằng tay rất tốn thời gian và dễ sai sót.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Quy định về chỉ số Tỷ lệ hủy đơn do lỗi người bán (Non-Fulfillment Rate - NFR) và Điểm phạt của các sàn TMĐT tại Việt Nam.
- Nguyên lý Quản trị Tồn kho Tập trung (Single Source of Truth - SSOT) và Tồn kho Khả dụng (Available-to-Promise - ATP).
- Quy định về giao kết hợp đồng điện tử và trách nhiệm cung ứng hàng hóa theo Nghị định 52/2013/NĐ-CP (sửa đổi bởi Nghị định 85/2021/NĐ-CP).

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách kênh bán & Gian hàng** | Số lượng cửa hàng POS, Website (Shopify/WooCommerce/Haravan...) và các gian hàng trên Shopee, TikTok, Lazada. |
| **Hệ thống trung tâm (Hub/OMS)** | Phần mềm quản lý bán hàng đa kênh (KiotViet, Sapo, Nhanh, Haravan, Pancake, Odoo...) đóng vai trò kho tổng. |
| **Bảng ánh xạ (Mapping) SKU** | Mối liên kết 1-1 hoặc 1-N (Combo) giữa SKU trên hệ thống trung tâm và ID/SKU sản phẩm trên từng sàn. |
| **Chính sách tồn kho đệm** | Ngưỡng tồn kho an toàn (Buffer Stock) hoặc tỷ lệ phân bổ tồn kho khi hàng sắp hết. |

## 4. Quy trình thực hiện từng bước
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

## 5. Công thức & Quy tắc kiểm soát
- Tồn kho khả dụng đẩy lên kênh bán (Sync Qty) = MAX(0, Tồn vật lý - Tồn đã đặt giữ chỗ - Tồn lỗi/hỏng - Buffer Stock).
- Tồn kho Combo = MIN(FLOOR(Tồn khả dụng thành phần i / Định mức thành phần i trong Combo)) với mọi thành phần i.
- Quy tắc ưu tiên: Khi tồn kho thực tế xuống dưới mức Buffer Stock, chỉ giữ lại hiển thị tại 1 kênh có biên lợi nhuận cao nhất hoặc tắt hoàn toàn trên sàn TMĐT để tránh phạt hủy đơn.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Marketing tự tạo sản phẩm mới hoặc chương trình Combo mới trên sàn TMĐT nhưng quên báo bộ phận kho mapping SKU vào phần mềm trung tâm.
- [!] Vừa bật đồng bộ tự động từ OMS vừa chạy tool kéo đơn/đẩy tồn của bên thứ ba khác gây xung đột ghi đè số liệu tồn kho.
- [!] Không tách phần tồn kho hàng trưng bày/hàng lỗi tại cửa hàng POS ra khỏi tồn kho khả dụng bán online dẫn đến nhận đơn nhưng không có hàng nguyên vẹn để giao.

### Checklist đầu ra bắt buộc
- [ ] Sơ đồ luồng dữ liệu đồng bộ tồn kho (OMS/POS <-> Website <-> Sàn TMĐT).
- [ ] Bảng đối chiếu Mapping 100% SKU đơn lẻ và SKU Combo trên tất cả các kênh.
- [ ] Bảng cấu hình ngưỡng Buffer Stock và quy tắc tính Tồn kho khả dụng (ATP).
- [ ] Checklist kiểm tra lỗi đồng bộ hàng ngày và quy trình xử lý trước giờ Flash Sale.
