# Đặc tả Đề bài & Yêu cầu Dự án Cơ sở Dữ liệu: Hệ thống Quản lý Đội xe (Motor Vehicle Pool) — Tiny College

**Môn học:** Hệ quản trị Cơ sở dữ liệu (Database Management Systems)  
**Chủ đề:** Mở rộng Hệ thống Quản lý Đào tạo — Phân hệ Quản lý Đội xe & Bảo trì (Case Study 12)  
**Hệ quản trị CSDL đề xuất:** MySQL 8.0+ 

---

## Phần 1: Mô tả Bài toán Nghiệp vụ (Phân tích & Diễn giải)

Ban giám hiệu trường **Tiny College** quyết định mở rộng hệ thống quản lý sinh viên hiện tại để bổ sung phân hệ **Quản lý Đội xe Công vụ (Motor Vehicle Pool)**. Toàn bộ phương tiện thuộc sở hữu của nhà trường được quản lý tập trung bởi **Trung tâm TFBS (Travel Far But Slowly Center)**.

### 1.1. Quy trình Mượn & Sử dụng Phương tiện
* **Đối tượng và mục đích sử dụng:** Giảng viên (Faculty) được phép đăng ký sử dụng xe của trường cho các chuyến công tác chính thức (giảng dạy tại cơ sở ngoài khuôn viên, tham dự hội thảo khoa học, đưa đón sinh viên đi thực tế, hoặc các hoạt động phục vụ cộng đồng).
* **Đặt xe (Reservation):** Mỗi khoa/phòng ban (Department) lập phiếu đặt xe cho giảng viên của mình. Thông tin đặt xe bao gồm: ngày dự kiến khởi hành, loại xe yêu cầu, điểm đến, và họ tên giảng viên được ủy quyền.
* **Nhận xe & Xuất bến (Checkout):** Khi đến nhận xe, giảng viên phải ký vào **Phiếu xuất xe (Checkout Form)** để ghi nhận việc nhận phương tiện và nhận kèm một **Phiếu hoàn thành chuyến đi (Trip Completion Form)**. Nhân viên trung tâm TFBS bàn giao xe cũng phải ký xác nhận trên phiếu xuất xe này.
* **Hoàn thành chuyến đi & Thanh toán nội bộ:** Sau khi kết thúc hành trình, giảng viên điền đầy đủ thông tin vào Phiếu hoàn thành chuyến đi, bao gồm:
  * Mã định danh giảng viên và mã định danh phương tiện.
  * Chỉ số công-tơ-mét (odometer) lúc bắt đầu và lúc kết thúc chuyến đi.
  * Các phản ánh về tình trạng kỹ thuật hoặc sự cố cần bảo trì (nếu có).
  * Số gallon nhiên liệu đã mua dọc đường (nếu có) kèm theo số thẻ tín dụng của trường dùng để thanh toán nhiên liệu (hóa đơn thẻ tín dụng phải được đính kèm phiếu).
* **Hạch toán chi phí theo Khoa:** Căn cứ trên phiếu hoàn thành chuyến đi, hệ thống sẽ tính phí sử dụng xe cho khoa chủ quản của giảng viên dựa trên tổng quãng đường di chuyển (hiệu số công-tơ-mét) nhân với đơn giá cước theo từng loại xe: *sedan, station wagon, panel truck, minivan,* hoặc *minibus*.

### 1.2. Quy trình Bảo trì & Sử dụng Phụ tùng
* **Khởi tạo Nhật ký Bảo trì (Maintenance Log):** Mọi hoạt động bảo dưỡng, sửa chữa đều do trung tâm TFBS thực hiện. Mỗi khi một phương tiện cần bảo trì, một bản ghi mới được tạo trên **Biểu mẫu Nhật ký Bảo trì** đánh số thứ tự trước, ghi nhận: mã phương tiện, mô tả sơ bộ loại bảo trì cần thực hiện, ngày lập phiếu (initial log entry date), ngày hoàn tất bảo trì, và thông tin thợ máy ký duyệt cho phép xe hoạt động trở lại. *(Lưu ý ràng buộc nghiệp vụ: Chỉ những thợ máy có chứng chỉ/quyền kiểm định — inspection authorization — mới được phép ký duyệt xuất xưởng).*
* **Chi tiết Bảo trì & Xuất kho Phụ tùng:** Ngay khi phiếu nhật ký bảo trì được khởi tạo, mã số phiếu này được chuyển sang **Phiếu Chi tiết Bảo trì (Maintenance Detail Form)** và đồng thời chuyển cho quản lý kho phụ tùng để lập **Phiếu Sử dụng Phụ tùng (Parts Usage Form)** có tham chiếu đến mã nhật ký bảo trì.
  * Phiếu chi tiết bảo trì bao gồm nhiều dòng hạng mục công việc riêng biệt: mô tả hạng mục bảo trì, phụ tùng đã sử dụng, và mã định danh của thợ máy trực tiếp thực hiện hạng mục đó.
* **Nghiệm thu & Lưu trữ:** Khi toàn bộ các hạng mục bảo trì hoàn tất, phiếu chi tiết bảo trì được đính kèm với phiếu nhật ký bảo trì, cập nhật ngày hoàn thành, và thợ máy có thẩm quyền kiểm định sẽ ký xác nhận bàn giao xe trở lại đội xe phục vụ. Hồ sơ hoàn chỉnh được lưu trữ phục vụ công tác thống kê, báo cáo bảo trì định kỳ.

> **Lưu ý thiết kế:** Cần phân biệt rõ giữa **Thực thể (Entity)** và **Thuộc tính (Attribute)** (ví dụ: loại xe và đơn giá cước theo dặm là thực thể tra cứu riêng, không tạo dư thừa thực thể không cần thiết; trạng thái chứng chỉ kiểm định của thợ máy là thuộc tính phân quyền nghiệp vụ).

---

## Phần 2: Chi tiết 9 Yêu cầu Thực hiện & Tiêu chí Đánh giá

### Yêu cầu 1: Thiết kế Sơ đồ Thực thể - Kết hợp (ERD)
* **Mục tiêu:** Mô hình hóa đầy đủ cấu trúc dữ liệu và quy tắc nghiệp vụ của hệ thống quản lý đội xe Tiny College bằng ký pháp chuẩn (Crow's Foot / Chen).
* **Nội dung cần trình bày:**
  * Xác định đầy đủ các thực thể chính (ví dụ: `DEPARTMENT`, `FACULTY`, `VEHICLE_TYPE`, `VEHICLE`, `RESERVATION`, `CHECKOUT`, `TRIP_COMPLETION`, `EMPLOYEE` / `MECHANIC`, `MAINTENANCE_LOG`, `MAINTENANCE_DETAIL`, `PART`, `PARTS_USAGE`...).
  * Xác định rõ Khóa chính (PK), Khóa ngoại (FK), thuộc tính bắt buộc (`NOT NULL`), thuộc tính suy diễn (derived attributes như tổng số dặm, tổng tiền cước nếu có).
  * Thể hiện chính xác bản số (Cardinality: `1:1`, `1:N`, `M:N`) và tính bắt buộc/tùy chọn (Optionality) trên từng mối quan hệ (ví dụ: một chuyến đi hoàn thành có thể phát sinh hoặc không phát sinh mua nhiên liệu/phản ánh bảo trì; một phiếu bảo trì gồm nhiều dòng chi tiết).

---

### Yêu cầu 2: Thiết kế CSDL đạt chuẩn 3NF từ ERD và Giải thích Quá trình Chuẩn hóa
* **Mục tiêu:** Chuyển đổi mô hình ERD sang lược đồ quan hệ chuẩn hóa ở dạng chuẩn 3 (Third Normal Form — 3NF) nhằm loại bỏ dư thừa dữ liệu và các dị thường cập nhật (Insert, Update, Delete Anomalies).
* **Nội dung cần trình bày:**
  * **Bước 1 — Dạng chuẩn 1 (1NF):** Đảm bảo mọi thuộc tính đều mang giá trị nguyên tử (atomic), không có nhóm lặp (ví dụ: tách các dòng hạng mục trong phiếu chi tiết bảo trì và phiếu sử dụng phụ tùng thành các bảng chi tiết riêng biệt), xác định khóa chính cho từng quan hệ.
  * **Bước 2 — Dạng chuẩn 2 (2NF):** Chứng minh không tồn tại phụ thuộc hàm bộ phận (Partial Dependency) đối với các bảng có khóa chính kết hợp (composite key).
  * **Bước 3 — Dạng chuẩn 3 (3NF):** Loại bỏ hoàn toàn phụ thuộc hàm bắc cầu (Transitive Dependency) — ví dụ: tách `VEHICLE_TYPE` (lưu đơn giá cước theo dặm) khỏi `VEHICLE`; tách `DEPARTMENT` khỏi `FACULTY` để thông tin khoa không phụ thuộc bắc cầu qua mã giảng viên.
  * Cung cấp danh sách lược đồ quan hệ hoàn chỉnh sau chuẩn hóa kèm giải thích phụ thuộc hàm (Functional Dependencies) cho từng bảng.

---

### Yêu cầu 3: Tạo các Bảng CSDL bằng Câu lệnh SQL (DDL)
* **Mục tiêu:** Triển khai lược đồ 3NF thành kịch bản SQL thực thi hoàn chỉnh (tương thích MySQL 8.0+).
* **Yêu cầu kỹ thuật:**
  * Tạo cơ sở dữ liệu riêng (ví dụ: `tiny_college_motor_pool`) với bộ mã `utf8mb4`.
  * Khai báo đầy đủ kiểu dữ liệu tối ưu (`INT`, `VARCHAR`, `DECIMAL(10,2)`, `DATE`, `DATETIME`, `BOOLEAN`, `VARBINARY` cho cột mã hóa).
  * Thiết lập đầy đủ các ràng buộc toàn vẹn dữ liệu:
    * `PRIMARY KEY` (tự tăng hoặc mã nghiệp vụ chuẩn).
    * `FOREIGN KEY` kèm hành động tham chiếu hợp lý (`ON UPDATE CASCADE`, `ON DELETE RESTRICT`).
    * `CHECK` constraints (ví dụ: công-tơ-mét kết thúc `>=` công-tơ-mét bắt đầu; ngày hoàn thành bảo trì `>=` ngày khởi tạo; số lượng phụ tùng sử dụng `> 0`; đơn giá cước `> 0`).
    * `UNIQUE` constraints (biển số xe, số khung VIN, email giảng viên/nhân viên).
    * `DEFAULT` values hợp lý (ví dụ: trạng thái xe mặc định `'AVAILABLE'`).

---

### Yêu cầu 4: Bổ sung Dữ liệu Mẫu bằng Câu lệnh SQL (DML)
* **Mục tiêu:** Khởi tạo dữ liệu giả lập nhất quán, phản ánh đúng logic nghiệp vụ thực tế để phục vụ kiểm thử.
* **Yêu cầu kỹ thuật:**
  * **Số lượng tối thiểu:** Ít nhất **20 bản ghi (rows) cho mỗi bảng** trong toàn bộ CSDL.
  * **Tính toàn vẹn & Logic nghiệp vụ:**
    * Dữ liệu phải tuân thủ thứ tự khóa ngoại (bảng cha trước, bảng con sau).
    * Đảm bảo sự đa dạng trạng thái: có xe đang sẵn sàng, xe đang đi công tác, xe đang bảo trì; có chuyến đi có đổ xăng bằng thẻ tín dụng trường và chuyến đi không đổ xăng; có thợ máy có chứng chỉ kiểm định (`has_inspection_auth = TRUE`) và thợ máy thường (`FALSE`) để kiểm thử ràng buộc nghiệm thu.
    * Chỉ số công-tơ-mét, ngày đặt xe, ngày nhận xe, ngày trả xe và ngày bảo trì phải hợp lý theo dòng thời gian.

---

### Yêu cầu 5: Cấp quyền Người dùng & Mã hóa Dữ liệu Nhạy cảm (Security)
* **Mục tiêu:** Đảm bảo an toàn thông tin, kiểm soát truy cập theo vai trò (RBAC) và bảo vệ dữ liệu nhạy cảm.
* **Nội dung cần thực hiện:**
  1. **Mã hóa dữ liệu nhạy cảm:**
     * Xác định các trường dữ liệu nhạy cảm cần bảo vệ: **số thẻ tín dụng của Tiny College** dùng thanh toán nhiên liệu trên phiếu hoàn thành chuyến đi, số giấy phép lái xe hoặc thông tin liên hệ cá nhân.
     * Sử dụng hàm mã hóa chuẩn của hệ quản trị CSDL (ví dụ trong MySQL: `AES_ENCRYPT()` / `AES_DECRYPT()` kết hợp khóa bí mật và vector khởi tạo `IV`, lưu trữ dưới dạng `VARBINARY`) để mã hóa dữ liệu khi chèn/cập nhật và giải mã có kiểm soát.
  2. **Quản lý người dùng & Phân quyền (DCL — `CREATE USER`, `CREATE ROLE`, `GRANT`, `REVOKE`):**
     * Tạo tối thiểu 3–4 nhóm vai trò/tài khoản thực tế:
       * `tfbs_admin`: Toàn quyền quản trị trên CSDL đội xe.
       * `tfbs_dispatcher` (Nhân viên điều phối TFBS): Quyền `SELECT`, `INSERT`, `UPDATE` trên các bảng đặt xe, xuất xe, hoàn thành chuyến đi; không được xóa lịch sử hay xem dữ liệu thẻ tín dụng giải mã.
       * `tfbs_mechanic` (Thợ máy): Quyền xem thông tin xe, cập nhật nhật ký và chi tiết bảo trì, ghi nhận xuất kho phụ tùng.
       * `dept_accountant` (Kế toán khoa/trường): Quyền `SELECT` trên các bảng/View hạch toán chi phí chuyến đi và bảo trì.

---

### Yêu cầu 6: Tạo 5 View (Khung nhìn Dữ liệu)
* **Mục tiêu:** Đóng gói các truy vấn phức tạp, che giấu cột nhạy cảm và hỗ trợ báo cáo nghiệp vụ nhanh chóng.
* **Gợi ý 5 View tiêu biểu:**
  1. `vw_department_billing_summary`: Tổng hợp chi phí sử dụng xe theo từng khoa/phòng ban (tổng số chuyến đi, tổng số dặm di chuyển, tổng tiền cước phải thanh toán).
  2. `vw_vehicle_availability_status`: Danh sách đội xe hiện tại kèm thông số loại xe, chỉ số công-tơ-mét hiện hành và trạng thái sẵn sàng phục vụ (loại trừ các xe đang xuất bến chưa trả hoặc đang trong xưởng bảo trì).
  3. `vw_active_maintenance_jobs`: Theo dõi các phiếu bảo trì chưa hoàn thành, thông tin xe, mô tả sự cố, số ngày đã nằm xưởng và thợ máy phụ trách.
  4. `vw_parts_consumption_report`: Thống kê tổng số lượng và chi phí phụ tùng đã tiêu thụ theo từng loại phụ tùng và từng hạng mục bảo trì.
  5. `vw_trip_fuel_audit`: Báo cáo kiểm toán nhiên liệu cho các chuyến đi có phát sinh đổ xăng (hiển thị 4 số cuối thẻ tín dụng đã che/masking an toàn, số gallon, quãng đường và mức tiêu thụ nhiên liệu trung bình).

---

### Yêu cầu 7: Viết Mô tả và Câu lệnh cho 10 Truy vấn SQL (`SELECT`)
* **Mục tiêu:** Khai thác dữ liệu đa chiều phục vụ quản lý vận hành, tài chính và bảo trì.
* **Yêu cầu kỹ thuật:** Viết rõ mục đích nghiệp vụ (bằng lời) đi kèm câu lệnh SQL hoàn chỉnh cho **10 truy vấn**, bao gồm đa dạng kỹ thuật (`INNER/LEFT JOIN`, `GROUP BY`, `HAVING`, Subquery, CTE `WITH`, Window Functions):
  1. Liệt kê lịch sử các chuyến công tác của từng giảng viên trong một khoảng thời gian cụ thể kèm tên khoa và điểm đến.
  2. Tính tổng quãng đường và chi phí cước phí mỗi khoa phải trả trong quý/năm, sắp xếp giảm dần theo chi phí.
  3. Tìm các phương tiện có tổng số dặm vận hành vượt ngưỡng định mức (ví dụ > 50,000 dặm) nhưng chưa có lịch bảo trì trong 6 tháng gần nhất.
  4. Thống kê tần suất sử dụng và doanh thu cước nội bộ theo từng loại xe (`sedan`, `minivan`, `minibus`...).
  5. Liệt kê các chuyến đi có phát sinh phản ánh sự cố kỹ thuật (`maintenance_complaints`) và đối chiếu xem xe đó đã được lập phiếu bảo trì ngay sau chuyến đi hay chưa.
  6. Tìm danh sách thợ máy có chứng chỉ kiểm định (`inspection_authorization`) kèm số lượng phiếu bảo trì họ đã nghiệm thu xuất xưởng.
  7. Xác định Top 5 phụ tùng được sử dụng nhiều nhất trong các đợt bảo trì và tổng giá trị xuất kho tương ứng.
  8. Tính mức tiêu thụ nhiên liệu trung bình (Miles Per Gallon — MPG) cho từng xe dựa trên các chuyến đi có đổ xăng.
  9. Tìm các giảng viên đặt xe nhưng không đến nhận xe (có bản ghi `RESERVATION` quá hạn nhưng không có bản ghi `CHECKOUT` tương ứng).
  10. Xếp hạng mức độ hoạt động (số chuyến đi & tổng quãng đường) của các xe trong cùng một nhóm loại xe bằng hàm cửa sổ (`RANK()` / `DENSE_RANK()`).

---

### Yêu cầu 8: Viết 5 Stored Procedure (Thủ tục Lưu trữ)
* **Mục tiêu:** Đóng gói các quy trình xử lý nghiệp vụ có tham số đầu vào/đầu ra (`IN`, `OUT`) và kiểm tra điều kiện logic trước khi thực thi.
* **Gợi ý 5 Stored Procedure tiêu biểu:**
  1. `sp_create_vehicle_reservation`: Kiểm tra tính khả dụng của loại xe vào ngày dự kiến khởi hành; nếu hợp lệ thì tạo phiếu đặt xe mới cho giảng viên.
  2. `sp_checkout_vehicle`: Xử lý quy trình xuất xe (ghi nhận giảng viên nhận xe, nhân viên TFBS bàn giao, cập nhật trạng thái xe sang `'IN_USE'`, khởi tạo phiếu hoàn thành chuyến đi rỗng chờ điền).
  3. `sp_complete_trip_and_bill`: Cập nhật chỉ số công-tơ-mét cuối, mã hóa số thẻ tín dụng nhiên liệu (nếu có), tự động tính tiền cước dựa trên bảng giá loại xe, cập nhật lại tổng số dặm của xe và chuyển trạng thái xe về `'AVAILABLE'` (hoặc `'MAINTENANCE_REQUIRED'` nếu có phản ánh hỏng hóc).
  4. `sp_add_maintenance_item_and_part`: Thêm một hạng mục công việc vào phiếu chi tiết bảo trì, đồng thời ghi nhận lượng phụ tùng xuất kho và trừ tồn kho tương ứng.
  5. `sp_release_vehicle_from_maintenance`: Nghiệm thu hoàn tất bảo trì — **kiểm tra bắt buộc** thợ máy ký duyệt phải có quyền kiểm định (`has_inspection_auth = TRUE`), nếu không thỏa mãn thì báo lỗi `SIGNAL SQLSTATE '45000'`; nếu hợp lệ thì cập nhật ngày hoàn thành và đưa xe trở lại trạng thái `'AVAILABLE'`.

---

### Yêu cầu 9: Viết 5 Transaction (Giao dịch Toàn vẹn Dữ liệu)
* **Mục tiêu:** Đảm bảo tính chất **ACID** (đặc biệt là tính nguyên tử Atomicity và tính nhất quán Consistency) cho các nghiệp vụ cập nhật đồng thời trên nhiều bảng, có xử lý lỗi (`DECLARE EXIT HANDLER FOR SQLEXCEPTION`, `ROLLBACK`, `COMMIT`).
* **Gợi ý 5 Transaction tiêu biểu:**
  1. **Giao dịch Xuất xe đồng bộ (Checkout Transaction):** Tạo bản ghi `CHECKOUT`, cập nhật trạng thái `RESERVATION` sang `'FULFILLED'`, và đổi trạng thái `VEHICLE` sang `'IN_USE'`. Nếu xe đang bảo trì hoặc đã có người khác lấy, thực hiện `ROLLBACK`.
  2. **Giao dịch Hoàn tất chuyến đi & Hạch toán cước (Trip Completion & Billing Transaction):** Cập nhật `TRIP_COMPLETION` (kèm mã hóa thẻ tín dụng), cập nhật chỉ số công-tơ-mét mới nhất cho `VEHICLE`, và ghi nhận công nợ/chi phí cho `DEPARTMENT`. Đảm bảo mọi bước thành công cùng lúc hoặc hủy bỏ toàn bộ nếu công-tơ-mét cuối nhỏ hơn công-tơ-mét đầu.
  3. **Giao dịch Khởi tạo Bảo trì & Phân bổ Phiếu (Initiate Maintenance Transaction):** Tạo phiếu `MAINTENANCE_LOG` mới, chuyển trạng thái `VEHICLE` sang `'IN_MAINTENANCE'`, và khởi tạo hạng mục chi tiết ban đầu trên `MAINTENANCE_DETAIL`.
  4. **Giao dịch Xuất kho Phụ tùng Bảo trì (Parts Allocation Transaction):** Ghi nhận bản ghi vào `PARTS_USAGE` và `MAINTENANCE_DETAIL`, đồng thời trừ số lượng tồn kho trong bảng `PART`. Nếu số lượng tồn kho sau khi trừ `< 0`, kích hoạt `ROLLBACK` để tránh âm kho.
  5. **Giao dịch Nghiệm thu Xuất xưởng (Maintenance Release Transaction):** Xác thực thẩm quyền kiểm định của thợ máy, cập nhật ngày hoàn tất trên `MAINTENANCE_LOG` và khôi phục trạng thái `'AVAILABLE'` cho `VEHICLE` một cách nguyên tử.

---

## Phần 3: Gợi ý Cấu trúc Sản phẩm Nộp bài

Để bài nộp đạt tính chuyên nghiệp và đầy đủ nhất, bạn nên tổ chức thành bộ tài liệu và mã nguồn như sau:
1. **Báo cáo Thiết kế (PDF / DOCX):** Trình bày sơ đồ ERD rõ nét, phân tích chuẩn hóa từng bước (1NF → 2NF → 3NF), giải thích cơ chế mã hóa & phân quyền, kèm ảnh chụp kết quả chạy thử nghiệm.
2. **Bộ Script SQL có đánh số thứ tự thực thi:**
   * `01_schema_ddl.sql`: Tạo CSDL, bảng, khóa chính/ngoại, ràng buộc `CHECK`, `UNIQUE`.
   * `02_seed_data_dml.sql`: Chèn ít nhất 20 dòng dữ liệu chuẩn xác cho mỗi bảng.
   * `03_security_encryption.sql`: Mã hóa dữ liệu nhạy cảm, tạo Role/User và phân quyền `GRANT`.
   * `04_views.sql`: Định nghĩa 5 View.
   * `05_queries.sql`: 10 câu truy vấn `SELECT` kèm chú thích mô tả.
   * `06_stored_procedures.sql`: 5 Stored Procedure.
   * `07_transactions.sql`: 5 Transaction minh họa kịch bản `COMMIT` và `ROLLBACK`.
