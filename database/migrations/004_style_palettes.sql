-- New appearance options: Windows Modern (light) and Glow (dark) VCL styles.
-- The original palette CHECK constraint was created anonymously, so find it
-- through its trigger source and replace it with a named constraint.
SET TERM ^ ;
EXECUTE BLOCK AS
DECLARE VARIABLE constraint_name VARCHAR(63);
BEGIN
  SELECT DISTINCT TRIM(rc.RDB$CONSTRAINT_NAME)
    FROM RDB$RELATION_CONSTRAINTS rc
    JOIN RDB$CHECK_CONSTRAINTS cc
      ON cc.RDB$CONSTRAINT_NAME = rc.RDB$CONSTRAINT_NAME
    JOIN RDB$TRIGGERS t
      ON t.RDB$TRIGGER_NAME = cc.RDB$TRIGGER_NAME
   WHERE rc.RDB$RELATION_NAME = 'USER_PREFERENCES'
     AND rc.RDB$CONSTRAINT_TYPE = 'CHECK'
     AND t.RDB$TRIGGER_SOURCE CONTAINING 'PALETTE'
    INTO :constraint_name;
  IF (constraint_name IS NOT NULL) THEN
    EXECUTE STATEMENT
      'ALTER TABLE USER_PREFERENCES DROP CONSTRAINT ' || constraint_name;
END^
SET TERM ; ^
ALTER TABLE USER_PREFERENCES ADD CONSTRAINT CHK_USER_PREFERENCES_PALETTE
  CHECK (PALETTE IN ('sage-green', 'rhema-teal', 'ocean-blue', 'graphite',
    'burgundy', 'windows-modern', 'glow'));
COMMIT;
