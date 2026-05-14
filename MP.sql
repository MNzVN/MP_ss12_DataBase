CREATE DATABASE IF NOT EXISTS mini_social;
USE mini_social;

-- Bảng Người dùng 
CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Bảng Bài viết
CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    is_deleted BOOLEAN DEFAULT FALSE, -- mở rộng 1
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Ràng buộc khóa ngoại ON DELETE CASCADE
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Thiết lập chỉ mục (Index) trên cột thời gian
CREATE INDEX idx_posts_created_at ON posts(created_at);

-- Bảng Lượt thích
CREATE TABLE likes (
    like_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- Bảng Bình luận
CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- Bảng Bạn bè
CREATE TABLE friends (
    friendship_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id1 INT NOT NULL,
    user_id2 INT NOT NULL,
    status ENUM('pending', 'accepted') DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id1) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id2) REFERENCES users(user_id) ON DELETE CASCADE
);

INSERT INTO users (username, email, password) VALUES
('nguyen_van_a', 'a@gmail.com', 'hash_pass_1'),
('tran_thi_b', 'b@gmail.com', 'hash_pass_2'),
('le_van_c', 'c@gmail.com', 'hash_pass_3');

INSERT INTO posts (user_id, content, is_deleted) VALUES
(1, 'Hôm nay trời đẹp quá!', FALSE),
(2, 'Vừa đi xem phim về, phim rất hay.', FALSE),
(2, 'Bài viết này mình lỡ đăng và muốn xóa (xóa mềm)', TRUE); -- Bài này sẽ bị ẩn ở thống kê

INSERT INTO likes (user_id, post_id) VALUES 
(2, 1), -- B thích bài của A
(3, 1), -- C thích bài của A
(1, 2); -- A thích bài thứ nhất của B

INSERT INTO comments (user_id, post_id, content) VALUES 
(2, 1, 'Đúng vậy!'), 
(3, 1, 'Cho mình đi chơi với!');

INSERT INTO friends (user_id1, user_id2, status) VALUES 
(1, 2, 'accepted'),
(1, 3, 'pending');

-- Chức năng 1
CREATE VIEW view_user_info AS
SELECT user_id, username, email, created_at
FROM users;

-- Chức năng 2
CREATE VIEW view_post_statistics AS
SELECT 
    p.post_id,
    p.content,
    u.username AS author,
    COUNT(DISTINCT l.like_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE -- mở rộng 2
GROUP BY p.post_id, p.content, u.username;

select * from view_post_statistics;

-- Chức năng 3
DELIMITER $$
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    DECLARE email_count INT;
    
    -- Kiểm tra xem email đã tồn tại chưa
    SELECT COUNT(*) INTO email_count FROM users WHERE email = p_email;
    
    IF email_count > 0 THEN
        -- Bắn ra lỗi (Custom Error) trong MySQL
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        -- Nếu chưa tồn tại thì thêm mới
        INSERT INTO users (username, email, password) 
        VALUES (p_username, p_email, p_password);
    END IF;
END$$

DELIMITER ;

-- Chức năng 4
DELIMITER $$

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content) 
    VALUES (p_user_id, p_content);
    SET p_new_post_id = LAST_INSERT_ID();
END$$

DELIMITER ;

-- chức năng 5
DELIMITER $$

CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT u.user_id, u.username, u.email
    FROM friends f
    -- Tìm thông tin người dùng từ user_id1 hoặc user_id2
    JOIN users u ON (u.user_id = f.user_id1 OR u.user_id = f.user_id2)
    WHERE 
        (f.user_id1 = p_user_id OR f.user_id2 = p_user_id)
        AND u.user_id != p_user_id
        AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END$$

DELIMITER ;