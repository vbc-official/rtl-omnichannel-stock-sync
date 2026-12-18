import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
