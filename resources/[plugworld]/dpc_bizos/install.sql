-- BizOS tables. Safe to run more than once.
CREATE TABLE IF NOT EXISTS `dpc_businesses` (
    `id`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name`        VARCHAR(64)  NOT NULL,
    `type`        VARCHAR(32)  NOT NULL,
    `owner`       VARCHAR(64)  NOT NULL,          -- Qbox citizenid
    `balance`     DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL,
    `created_at`  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_biz_owner` (`owner`),
    CONSTRAINT `chk_biz_balance` CHECK (`balance` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `dpc_employees` (
    `business_id` INT UNSIGNED NOT NULL,
    `citizenid`   VARCHAR(64)  NOT NULL,
    `name`        VARCHAR(64)  NOT NULL,
    `rank`        TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `hired_at`    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`business_id`, `citizenid`),
    INDEX `idx_emp_citizen` (`citizenid`),
    CONSTRAINT `fk_emp_biz` FOREIGN KEY (`business_id`) REFERENCES `dpc_businesses` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `dpc_transactions` (
    `id`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `business_id` INT UNSIGNED NOT NULL,
    `amount`      DECIMAL(14,2) NOT NULL,          -- positive in, negative out
    `kind`        VARCHAR(24)  NOT NULL,           -- deposit, withdraw, mission, ...
    `actor`       VARCHAR(64)  NULL,
    `note`        VARCHAR(128) NULL,
    `created_at`  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_tx_biz` (`business_id`, `created_at`),
    CONSTRAINT `fk_tx_biz` FOREIGN KEY (`business_id`) REFERENCES `dpc_businesses` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
