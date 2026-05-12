create database StudentManagement;

use StudentManagement;

create table students(
	student_id varchar(5) primary key,
    full_name varchar(50) not null,
    total_debt decimal(10,2) default 0
);

create table subjects(
	subject_id varchar(5) primary key,
    subject_name varchar(50) not null,
    credits int check (credits > 0)
);

create table grades(
	student_id varchar(5),
    foreign key (student_id) references students(student_id),
	subject_id varchar(5),
    foreign key (subject_id) references subjects(subject_id),
    primary key(student_id,subject_id),
    score decimal(4,2) check (score between 0 and 10)
);

create table grade_log(
	log_id int primary key auto_increment,
    student_id varchar(5),
    foreign key (student_id) references students(student_id),
    old_score decimal(4,2),
    new_score decimal(4,2),
    change_date datetime default (current_timestamp())
);

-- Câu 1 (Trigger - 20đ): Nhà trường yêu cầu điểm số (score) nhập vào hệ thống
-- phải luôn hợp lệ (từ 0 đến 10). Hãy viết một Trigger có tên tg_check_score
-- chạy trước khi thêm (BEFORE INSERT) dữ liệu vào bảng grades.
-- ○ Nếu người dùng nhập score < 0 thì tự động gán về 0.
-- ○ Nếu người dùng nhập score > 10 thì tự động gán về 10.

DELIMITER $$

-- Tạo trigger
create trigger tg_check_score 

before insert on grades

for each row

begin
	-- Nếu người dùng nhập score < 0 thì tự động gán về 0.
	if new.score < 0 then 
		set new.score = 0;
	-- Nếu người dùng nhập score > 10 thì tự động gán về 10.
    elseif new.score > 10 then 
		set new.score = 10;
    end if;
end $$

DELIMITER ;

-- Câu 2 (Transaction - 20đ): Viết một đoạn script sử dụng Transaction để thêm
-- một sinh viên mới. Yêu cầu đảm bảo tính trọn vẹn "All or Nothing" của dữ
-- liệu:
-- ○ Bắt đầu Transaction.
-- ○ Thêm sinh viên mới vào bảng students: student_id = 'SV02', full_name
-- = 'Ha Bich Ngoc'.
-- ○ Cập nhật nợ học phí (total_debt) cho sinh viên này là 5,000,000.
-- ○ Xác nhận (COMMIT) Transaction.

-- Bắt đầu Transaction.
start transaction ;

-- Thêm sinh viên mới vào bảng students: student_id = 'SV02', full_name = 'Ha Bich Ngoc'.
insert into students(student_id,full_name)
values ('SV02', 'Ha Bich Ngoc');

-- Cập nhật nợ học phí (total_debt) cho sinh viên này là 5,000,000.
update students
set total_debt = 5000000
where student_id = 'SV02';

-- Xác nhận (COMMIT) Transaction.
commit;

-- Câu 3 (Trigger - 15đ): Để chống tiêu cực trong thi cử, mọi hành động sửa đổi
-- điểm số cần được ghi lại. Hãy viết Trigger tên tg_log_grade_update chạy sau
-- khi cập nhật (AFTER UPDATE) trên bảng grades.
-- ○ Yêu cầu: Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng
-- grade_log với các thông tin: student_id, old_score (lấy từ OLD),
-- new_score (lấy từ NEW), và change_date là thời gian hiện tại (NOW()).

DELIMITER $$

-- Tạo trigger
create trigger tg_log_grade_update

after update on grades

for each row

begin
	-- Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng
	-- grade_log với các thông tin: student_id, old_score (lấy từ OLD),
	-- new_score (lấy từ NEW), và change_date là thời gian hiện tại (NOW()).
	if new.score <> old.score then
		insert into grade_log(student_id, old_score, new_score, change_date)
        values (old.student_id, old.score, new.score, now());
	end if;
end $$

DELIMITER ;

-- Câu 4 (Transaction & Procedure cơ bản - 15đ): Viết một Stored Procedure
-- đơn giản tên sp_pay_tuition thực hiện việc đóng học phí cho sinh viên 'SV01'
-- với số tiền 2,000,000.
-- ○ Bắt đầu Transaction.
-- ○ Trừ 2,000,000 trong cột total_debt của bảng students (student_id =
-- 'SV01').
-- ○ Kiểm tra logic: Nếu sau khi trừ, total_debt < 0, hãy ROLLBACK để
-- hủy bỏ. Ngược lại, hãy COMMIT.

DELIMITER $$

-- Tạo procedure
create procedure sp_pay_tuition(
	in v_student_id varchar(5),
    in v_pay_money decimal(10,2)
)

begin 
	-- Khai báo biến cần thiết
	declare v_total_debt decimal(10,2);
    
    -- Lấy số nợ thông qua id của học sinh từ bảng học sinh rồi gán cho biến mình tạo
    select total_debt into v_total_debt
    from students
    where student_id = v_student_id;
    
    -- Bắt đầu transaction
    start transaction;
    
    -- Trừ 2,000,000 trong cột total_debt của bảng students (student_id = 'SV01').
    update students
    set total_debt = v_total_debt - v_pay_money
    where student_id = v_student_id;
    
    -- Nếu sau khi trừ, total_debt < 0, hãy ROLLBACK để hủy bỏ.
	if v_total_debt < v_pay_money then
		rollback;
    -- Ngược lại, hãy COMMIT    
	else 
		commit;
	end if;
end $$

DELIMITER ;

-- Câu 5 (Trigger nâng cao - 30đ): Viết Trigger tên tg_prevent_pass_update.
-- ○ Quy tắc nghiệp vụ: Sinh viên đã qua môn (Điểm cũ >= 4.0) thì không
-- được phép sửa điểm nữa để đảm bảo tính minh bạch.
-- ○ Yêu cầu: Viết trigger BEFORE UPDATE trên bảng grades. Nếu điểm
-- cũ (OLD.score) >= 4.0, hãy hủy thao tác cập nhật bằng cách phát sinh
-- lỗi (Sử dụng SIGNAL SQLSTATE với thông báo lỗi tùy ý)

DELIMITER $$

-- Tạo trigger
create trigger tg_prevent_pass_update

before update on grades

for each row

begin
	-- Nếu điểm cũ (OLD.score) >= 4.0, hãy hủy thao tác cập nhật bằng cách phát sinh
	-- lỗi (Sử dụng SIGNAL SQLSTATE với thông báo lỗi tùy ý)
	if old.score >= 4.0 then
		signal sqlstate '45000'
			set message_text = 'Sinh viên đã qua môn (Điểm cũ >= 4.0) thì không
								được phép sửa điểm nữa để đảm bảo tính minh bạch.';
	end if;
end $$

DELIMITER ;