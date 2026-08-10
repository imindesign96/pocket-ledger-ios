# Xây PocketLedger offline-first: bài học quan trọng hơn việc dựng UI

Một ứng dụng chi tiêu nhìn bên ngoài khá đơn giản: nhập cửa hàng, số tiền và category. Phần khó thực sự xuất hiện khi người dùng mất mạng, request timeout, OCR đọc sai, hoặc hai thiết bị sửa cùng một record.

## Local trước, server sau

PocketLedger lưu thay đổi vào SwiftData trước. UI đọc lại local store và phản hồi ngay; mutation tương ứng được đưa vào hàng đợi. Nhờ vậy network failure không biến thành lỗi nhập liệu.

Hàng đợi chỉ giữ mutation mới nhất của mỗi expense. Nếu người dùng sửa số tiền ba lần khi offline, server không cần nhận ba phiên bản trung gian.

## Idempotency không giống optimistic concurrency

Hai cơ chế giải quyết hai vấn đề khác nhau:

- Idempotency ngăn một request bị retry tạo kết quả hai lần.
- Optimistic concurrency phát hiện người dùng đang sửa từ một server version đã cũ.

Mutation gửi `base_version`. Server chỉ chấp nhận khi version hiện tại vẫn bằng base version đó. Nếu không, client lưu conflict thay vì âm thầm ghi đè.

## OCR chỉ tạo draft

Vision nhận diện text nhưng không hiểu chắc chắn đâu là tổng thanh toán. Parser ưu tiên các dòng có `Total`, `合計`, hoặc `Tổng`, sau đó mới fallback về số tiền cuối. Confidence được hiển thị để người dùng review.

Quyết định quan trọng là OCR không bao giờ lưu expense trực tiếp. Người dùng vẫn là bước xác nhận cuối cùng.

## Native surface dùng chung domain

Widget đọc snapshot qua App Group. Live Activity theo dõi một shopping session. App Intent ghi quick draft để app chính lưu qua cùng repository. Các surface này không tự tạo một business rule thứ hai.

## Điều tôi sẽ cải thiện cho production

- Refresh-token rotation và server-side user authorization.
- PostgreSQL thay cho memory store.
- NWPathMonitor kết hợp exponential backoff.
- Màn hình chọn local/server value khi conflict.
- BackgroundTasks cho queue replay.
- StoreKit configuration và server entitlement verification.
- Localization đầy đủ, privacy manifest và accessibility audit.

Giá trị lớn nhất của project không phải số framework được import. Đó là khả năng chỉ ra source of truth, ownership của mỗi task, failure mode và lý do dữ liệu không bị mất hoặc ghi đè im lặng.
