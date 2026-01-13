CREATE DATABASE StudentDB;
USE StudentDB;
-- 1. Bảng Khoa
CREATE TABLE Department (
    DeptID CHAR(5) PRIMARY KEY,
    DeptName VARCHAR(50) NOT NULL
);

-- 2. Bảng SinhVien
CREATE TABLE Student (
    StudentID CHAR(6) PRIMARY KEY,
    FullName VARCHAR(50),
    Gender VARCHAR(10),
    BirthDate DATE,
    DeptID CHAR(5),
    FOREIGN KEY (DeptID) REFERENCES Department(DeptID)
);

-- 3. Bảng MonHoc
CREATE TABLE Course (
    CourseID CHAR(6) PRIMARY KEY,
    CourseName VARCHAR(50),
    Credits INT
);

-- 4. Bảng DangKy
CREATE TABLE Enrollment (
    StudentID CHAR(6),
    CourseID CHAR(6),
    Score FLOAT,
    PRIMARY KEY (StudentID, CourseID),
    FOREIGN KEY (StudentID) REFERENCES Student(StudentID),
    FOREIGN KEY (CourseID) REFERENCES Course(CourseID)
);
INSERT INTO Department VALUES
('IT','Information Technology'),
('BA','Business Administration'),
('ACC','Accounting');

INSERT INTO Student VALUES
('S00001','Nguyen An','Male','2003-05-10','IT'),
('S00002','Tran Binh','Male','2003-06-15','IT'),
('S00003','Le Hoa','Female','2003-08-20','BA'),
('S00004','Pham Minh','Male','2002-12-12','ACC'),
('S00005','Vo Lan','Female','2003-03-01','IT'),
('S00006','Do Hung','Male','2002-11-11','BA'),
('S00007','Nguyen Mai','Female','2003-07-07','ACC'),
('S00008','Tran Phuc','Male','2003-09-09','IT');

INSERT INTO Course VALUES
('C00001','Database Systems',3),
('C00002','C Programming',3),
('C00003','Microeconomics',2),
('C00004','Financial Accounting',3);

INSERT INTO Enrollment VALUES
('S00001','C00001',8.5),
('S00001','C00002',7.0),
('S00002','C00001',6.5),
('S00003','C00003',7.5),
('S00004','C00004',8.0),
('S00005','C00001',9.0),
('S00006','C00003',6.0),
('S00007','C00004',7.0),
('S00008','C00001',5.5),
('S00008','C00002',6.5);

-- Phần A
-- 1. Tạo View View_StudentBasic hiển thị: StudentID, FullName , DeptName. Sau đó truy vấn toàn bộ View_StudentBasic;
CREATE VIEW View_StudentBasic AS 
SELECT s.StudentID, s.FullName, d.DeptName FROM Student s
JOIN department d on s.DeptID = d.DeptID;

-- 2. Tạo Regular Index cho cột FullName của bảng Student.
CREATE INDEX idx_studentname ON Student(FullName);
-- 3. Viết Stored Procedure GetStudentsIT
DELIMITER //
CREATE PROCEDURE GetStudentsIT ()
-- hiển thị toàn bộ sinh viên thuộc khoa Information Technology trong bảng Student + DeptName từ bảng Department.
BEGIN
	SELECT s.StudentID, s.FullName, d.DeptName FROM Student s
	JOIN department d ON s.DeptID = d.DeptID
    WHERE DeptName = 'Information Technology';
END //
CALL GetStudentsIT();

-- Phần B
-- 4a. Tạo View View_StudentCountByDept hiển thị: DeptName, TotalStudents (số sinh viên mỗi khoa).
CREATE VIEW View_StudentCountByDept AS SELECT d.DeptName, COUNT(s.StudentID)'TotalStudents' FROM student s
JOIN department d ON s.DeptID = d.DeptID   
GROUP BY s.DeptID;
SELECT * FROM View_StudentCountByDept;
-- 4b. Từ View trên, viết truy vấn hiển thị khoa có nhiều sinh viên nhất.
SELECT * FROM View_StudentCountByDept
ORDER BY TotalStudents DESC
LIMIT 1;

-- 5a. Viết Stored Procedure GetTopScoreStudent
DELIMITER //

CREATE PROCEDURE GetTopScoreStudent (
    IN p_CourseID CHAR(6)
)
BEGIN
    SELECT s.StudentID, s.FullName, c.CourseName, e.Score FROM Enrollment e
    JOIN Student s ON e.StudentID = s.StudentID
    JOIN Course c ON e.CourseID = c.CourseID
    WHERE e.CourseID = p_CourseID AND e.Score = (
          SELECT MAX(Score) FROM Enrollment
          WHERE CourseID = p_CourseID
      );
END //

DELIMITER ;

-- 5b. Gọi thủ tục trên để tìm sinh viên có điểm cao nhất môn Database Systems (C00001).
CALL GetTopScoreStudent('C00001');
	
-- Phần C 
-- 6.Nhà trường muốn quản lý việc cập nhật điểm cho môn
--  Database Systems (C00001) theo quy tắc:
-- 1.	Chỉ cho phép cập nhật điểm cho sinh viên thuộc khoa IT.
-- 2.	Nếu điểm mới > 10 → tự động gán = 10.
-- 3.	Việc cập nhật phải thực hiện thông qua Stored Procedure.
-- 4.	Dữ liệu cập nhật phải đảm bảo không vi phạm điều kiện của View.
-- Yêu cầu thực hiện: 
-- a) – Tạo VIEW
-- ●	Tạo View View_IT_Enrollment_DB
-- ●	Hiển thị các sinh viên:
-- ○	Thuộc khoa IT
-- ○	Đăng ký môn C00001
-- ●	View phải có WITH CHECK OPTION.
CREATE VIEW View_IT_Enrollment_DB AS
SELECT e.StudentID, e.CourseID, e.Score FROM Enrollment e
JOIN Student s ON e.StudentID = s.StudentID
WHERE s.DeptID = 'IT' AND e.CourseID = 'C00001'
WITH CHECK OPTION;
-- b)Viết Stored Procedure UpdateScore_IT_DB
-- ●	Tham số:
-- ○	IN p_StudentID
-- ○	INOUT p_NewScore
-- ●	Xử lý:
-- ○	Nếu p_NewScore > 10 → gán lại = 10
-- ○	Cập nhật điểm thông qua View View_IT_Enrollment_DB.
DELIMITER //

CREATE PROCEDURE UpdateScore_IT_DB (
    IN p_StudentID CHAR(6),
    INOUT p_NewScore FLOAT
)
BEGIN
    -- Nếu điểm > 10 thì gán = 10
    IF p_NewScore > 10 THEN
        SET p_NewScore = 10;
    END IF;

    -- Cập nhật điểm thông qua VIEW
    UPDATE View_IT_Enrollment_DB
    SET Score = p_NewScore
    WHERE StudentID = p_StudentID;
END //

DELIMITER ;

-- c) GỌI THỦ TỤC
-- viết lệnh CALL để kiểm tra thủ tục:
-- ●	Yêu cầu:
-- ○	Khai báo biến để nhận giá trị INOUT.
-- ○	Gọi thủ tục để cập nhật điểm cho một sinh viên bất kỳ thuộc khoa IT.
-- ●	Sau khi gọi:
-- ○	Hiển thị lại giá trị điểm mới.
-- ○	Kiểm tra dữ liệu trong View View_IT_Enrollment_DB.
-- Khai báo biến nhận INOUT
SET @newScore = 11;

-- Gọi thủ tục (ví dụ sinh viên S00001 – khoa IT)
CALL UpdateScore_IT_DB('S00001', @newScore);

-- Hiển thị điểm sau khi cập nhật
SELECT @newScore AS UpdatedScore;

-- Kiểm tra dữ liệu trong View
SELECT * FROM View_IT_Enrollment_DB;





