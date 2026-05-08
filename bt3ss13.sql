-- Phần 1: Phân tích & Giải pháp
-- 1. Đề xuất cấu trúc bảng Price_Changes_Log

-- Bảng log cần lưu:

-- Mã log
-- Mã thuốc
-- Giá cũ
-- Giá mới
-- Trạng thái (TĂNG GIÁ / GIẢM GIÁ)
-- Số tiền chênh lệch
-- Thời gian thay đổi
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);
-- 2. Phân tích Trigger & Logic xử lý
-- Thời điểm Trigger

-- Dùng:

-- BEFORE UPDATE

-- Vì cần:

-- Chặn ngay khi nhập giá âm hoặc bằng 0
-- Kiểm tra dữ liệu trước khi ghi xuống bảng
-- 3. Logic OLD và NEW
-- OLD.price → giá thuốc cũ trong database
-- NEW.price → giá mới nhân viên vừa nhập
-- Luồng xử lý
-- Trường hợp 1: Giá mới <= 0
-- NEW.price <= 0

-- → Chặn cập nhật bằng SIGNAL

-- Trường hợp 2: Giá tăng
NEW.price > OLD.price

→ Ghi log:

TĂNG GIÁ
Chênh lệch = NEW.price - OLD.price
-- Trường hợp 3: Giá giảm
NEW.price < OLD.price

→ Ghi log:

GIẢM GIÁ
Chênh lệch = OLD.price - NEW.price
-- Trường hợp 4: Giá không đổi
NEW.price = OLD.price

→ Không ghi log.

-- Phần 2: Triển khai
-- 1. Tạo bảng log
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);
-- 2. Tạo Trigger kiểm soát & ghi log
DELIMITER $$

CREATE TRIGGER trg_LogMedicinePriceChanges
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN

    -- Chặn giá âm hoặc bằng 0
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Gia thuoc moi khong hop le';
    END IF;

    -- Trường hợp tăng giá
    IF NEW.price > OLD.price THEN

        INSERT INTO Price_Changes_Log (
            medicine_id,
            old_price,
            new_price,
            change_type,
            difference_amount
        )
        VALUES (
            OLD.medicine_id,
            OLD.price,
            NEW.price,
            'TANG GIA',
            NEW.price - OLD.price
        );

    END IF;

    -- Trường hợp giảm giá
    IF NEW.price < OLD.price THEN

        INSERT INTO Price_Changes_Log (
            medicine_id,
            old_price,
            new_price,
            change_type,
            difference_amount
        )
        VALUES (
            OLD.medicine_id,
            OLD.price,
            NEW.price,
            'GIAM GIA',
            OLD.price - NEW.price
        );

    END IF;

END $$

DELIMITER ;
-- Phần 3: Kiểm thử
-- 1. Tăng giá hợp lệ
UPDATE Medicines
SET price = 20000
WHERE medicine_id = 1;

-- Sinh log:
change_type	difference_amount
TANG GIA	5000
-- 2. Giảm giá hợp lệ
UPDATE Medicines
SET price = 12000
WHERE medicine_id = 1;


-- change_type	difference_amount
-- GIAM GIA	8000
-- 3. Cập nhật tồn kho (không đổi giá)
UPDATE Medicines
SET stock = 300
WHERE medicine_id = 1;

-- Thành công
-- Không sinh log rác.

-- 4. Nhập giá âm
UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1;

--  Kết quả:

ERROR 1644 (45000): Loi: Gia thuoc moi khong hop le