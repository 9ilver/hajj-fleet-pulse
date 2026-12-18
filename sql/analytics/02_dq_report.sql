SELECT 'Total Raw Records' AS metric,
       COUNT(*) AS total
FROM raw.position

UNION ALL

SELECT 'Clean Records', COUNT(DISTINCT position_id)
FROM silver.position
UNION ALL

SELECT 'Rejected Records', COUNT(DISTINCT position_id)
FROM dq.rejected_position

UNION ALL

SELECT 'Missing Fields', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'missing_fields'

UNION ALL

SELECT 'Invalid Coordinates', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'invalid_coordinates'

UNION ALL

SELECT 'Zero Coordinates', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'zero_coordinates'

UNION ALL

SELECT 'Duplicates', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'duplicate'

UNION ALL

SELECT 'Repeated Timestamps', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'repeated_timestamp'

UNION ALL

SELECT 'Unknown Buses', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'unknown_bus'

UNION ALL

SELECT 'Invalid Speed or Heading', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'invalid_speed_heading'

UNION ALL

SELECT 'Late Data', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'late_data'

UNION ALL

SELECT 'Clock Skew', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'clock_skew'

UNION ALL

SELECT 'Out of Order', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'out_of_order'

UNION ALL

SELECT 'Impossible Jumps', COUNT(*)
FROM dq.rejected_position
WHERE reason = 'impossible_jump';