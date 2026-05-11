-- Tạo procedure FindEmptyBed để tìm giường
-- Nhận vào khoa cần tìm  và trả về mã giường trống
-- Tạo  procedure ProcessHospitalAdmission là thủ tục chính để xử lí logic
-- nó sẽ nhận output của FindEmptyBed , sau đó dựa trên kết quả để thục hiện các thao tác khác

-- Procedure tìm giường
DELIMITER //
CREATE PROCEDURE FindEmptyBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id 
      AND patient_id IS NULL
    LIMIT 1;
END //
DELIMITER ;

-- Procedure chính
DELIMITER //
CREATE PROCEDURE ProcessHospitalAdmission(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_dept_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_bed_id INT DEFAULT NULL; 		
    DECLARE v_is_admitted INT DEFAULT 0;
    DECLARE v_new_appt_id INT;
    
    -- Bẫy lỗi hệ thống
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống: Giao dịch thất bại và đã được hoàn tác!';
    END;

    START TRANSACTION;
	-- Kiểm tra xem bệnh nhân đã có giường ở khoa khác hay chưa
    SELECT COUNT(*) INTO v_is_admitted
    FROM Beds
    WHERE patient_id = p_patient_id;

    IF v_is_admitted > 0 THEN
        SET p_message = 'Từ chối: Bệnh nhân đang lưu trú';
        ROLLBACK;
    ELSE
        -- Gọi FindEmptyBed tìm giường
        CALL FindEmptyBed(p_dept_id, v_bed_id);
        
        IF v_bed_id IS NULL THEN
            SET p_message = 'Từ chối: Khoa hiện đã hết giường';
            ROLLBACK;
        ELSE
	
            -- Tạo Lịch khám mới
            INSERT INTO Appointments (patient_id, doctor_id,appointment_date, status)
            VALUES (p_patient_id, p_doctor_id,p_appointment_date,'Pending');

            --  Gán giường bệnh
            UPDATE Beds
            SET patient_id = p_patient_id
            WHERE bed_id = v_bed_id;

            SET p_message = 'Thành công: Đã tạo lịch khám và xếp giường';
            COMMIT;
        END IF;
    END IF;
END //
DELIMITER ;
DROP PROCEDURE ProcessHospitalAdmission;
-- Nhập thành công: bệnh nhân 3 vào khoa 2
CALL ProcessHospitalAdmission(3, 102, '2026-05-15 10:00:00', 2, @msg);
SELECT @msg;
--  hết giương trống 
CALL ProcessHospitalAdmission(4, 201, '2026-05-15 08:30:00', 1, @msg);
SELECT @msg;
-- Bệnh nhân đang lưu trú 
CALL ProcessHospitalAdmission(1,101,'2026-05-15 08:00:00',2,@msg);
SELECT @msg;
-- Khoa không tồn tại
CALL ProcessHospitalAdmission(4, 102, '2026-05-15 09:00:00', 999, @msg);
SELECT @msg;

