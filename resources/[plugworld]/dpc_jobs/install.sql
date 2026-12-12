-- dpc_jobs tables. Safe to run more than once.
CREATE TABLE IF NOT EXISTS `dpc_job_xp` (
    `citizenid` VARCHAR(64) NOT NULL,
    `job`       VARCHAR(64) NOT NULL,
    `xp`        INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`citizenid`, `job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `dpc_mission_log` (
    `id`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid`   VARCHAR(64)  NOT NULL,
    `job`         VARCHAR(64)  NOT NULL,
    `mission_id`  VARCHAR(64)  NOT NULL,
    `status`      ENUM('completed','failed','abandoned','expired') NOT NULL,
    `reward_cash` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    `reward_xp`   INT NOT NULL DEFAULT 0,
    `business_id` INT UNSIGNED NULL,
    `started_at`  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `finished_at` TIMESTAMP NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_log_player_day` (`citizenid`, `finished_at`),
    INDEX `idx_log_mission` (`mission_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `dpc_mission_cooldowns` (
    `citizenid`    VARCHAR(64) NOT NULL,
    `mission_id`   VARCHAR(64) NOT NULL,
    `available_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`, `mission_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
