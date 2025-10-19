-- Initialize database schema for Flask application
USE myapp;

-- Create user table if it doesn't exist
CREATE TABLE IF NOT EXISTS user (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(25) UNIQUE NOT NULL,
    email VARCHAR(25),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Create index for faster lookups
CREATE INDEX idx_username ON user(username);

-- Grant privileges (redundant but ensures permissions)
GRANT ALL PRIVILEGES ON myapp.* TO 'flaskuser'@'%';
FLUSH PRIVILEGES;
