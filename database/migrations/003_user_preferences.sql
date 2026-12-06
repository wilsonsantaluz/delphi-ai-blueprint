-- Per-user desktop appearance preferences (screen 10, Settings).
CREATE TABLE USER_PREFERENCES (
  USER_ID VARCHAR(36) NOT NULL PRIMARY KEY REFERENCES USER_ACCOUNTS(ID),
  THEME_MODE VARCHAR(10) DEFAULT 'light' NOT NULL
    CHECK (THEME_MODE IN ('light', 'dark')),
  PALETTE VARCHAR(24) DEFAULT 'sage-green' NOT NULL
    CHECK (PALETTE IN ('sage-green', 'rhema-teal', 'ocean-blue', 'graphite', 'burgundy')),
  UPDATED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);
COMMIT;
