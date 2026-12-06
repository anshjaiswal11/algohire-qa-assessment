-- Part 5. Run on a fresh PostgreSQL database using fixture.sql first.
-- Assumptions: confirmed status is case-normalized for operational calculations.
-- Stays are [check-in, checkout); nonpositive durations do not occupy inventory.
-- Q01. Count and sum all status-confirmed records per known room, including suspect rows for reconciliation.
SELECT r.id AS room_id, r.room_number, COUNT(b.id) AS confirmed_bookings,
       COALESCE(SUM(b.totalprice), 0) AS booked_value
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.id AND lower(b.status) = 'confirmed'
GROUP BY r.id, r.room_number
ORDER BY r.id;

-- Q02. Find known guest IDs with multiple booking records across all statuses.
SELECT g.id AS guest_id, g.firstname, g.lastname, COUNT(*) AS booking_count
FROM guests g JOIN bookings b ON b.guest_id = g.id
GROUP BY g.id, g.firstname, g.lastname HAVING COUNT(*) > 1
ORDER BY g.id;

-- Q03. Return rooms with no confirmed positive-duration stay intersecting either requested night.
SELECT r.id AS room_id, r.room_number
FROM rooms r
WHERE NOT EXISTS (
    SELECT 1 FROM bookings b
    WHERE b.room_id = r.id AND lower(b.status) = 'confirmed'
      AND b.checkout > b.checkin
      AND b.checkin < DATE '2026-03-14' AND b.checkout > DATE '2026-03-12'
)
ORDER BY r.id;

-- Q04. Clip each confirmed stay to March and show gross booked nights and distinct occupied nights.
WITH march AS (
    SELECT id, room_id, greatest(checkin, DATE '2026-03-01') AS start_date,
           least(checkout, DATE '2026-04-01') AS end_date
    FROM bookings
    WHERE lower(status) = 'confirmed' AND checkout > checkin
      AND checkin < DATE '2026-04-01' AND checkout > DATE '2026-03-01'
), room_nights AS (
    SELECT m.room_id, m.id, n::date AS night
    FROM march m CROSS JOIN LATERAL
    generate_series(m.start_date, m.end_date - 1, interval '1 day') AS t(n)
)
SELECT r.id AS room_id, r.room_number,
       COUNT(n.night) AS booked_nights, COUNT(DISTINCT n.night) AS occupied_nights
FROM rooms r LEFT JOIN room_nights n ON n.room_id = r.id
GROUP BY r.id, r.room_number ORDER BY r.id;

-- A01 / DATA-01. Find pairs of confirmed bookings that occupy the same room on the same night.
SELECT a.room_id, a.id AS first_booking, b.id AS second_booking,
       greatest(a.checkin,b.checkin) AS overlap_start,
       least(a.checkout,b.checkout) AS overlap_end_exclusive,
       least(a.checkout,b.checkout)-greatest(a.checkin,b.checkin) AS double_booked_nights
FROM bookings a JOIN bookings b ON a.room_id = b.room_id AND a.id < b.id
WHERE lower(a.status) = 'confirmed' AND lower(b.status) = 'confirmed'
  AND a.checkout > a.checkin AND b.checkout > b.checkin
  AND a.checkin < b.checkout AND b.checkin < a.checkout
ORDER BY a.room_id, a.id, b.id;

-- A02-A18. Produce one deterministic result set across all remaining data-quality rules.
WITH pay AS (
    SELECT booking_id,
      SUM(amount) FILTER (WHERE status='captured' AND kind='charge') AS captured_charge,
      SUM(amount) FILTER (WHERE status='captured' AND kind='refund') AS captured_refund
    FROM payments GROUP BY booking_id
), issues AS (
    -- A02. Detect reverse, zero-night, or missing stay dates before running availability arithmetic.
    SELECT 'A02 invalid stay' AS audit, id::text AS record_ids,
           concat(checkin,' to ',checkout) AS detail
    FROM bookings WHERE checkin IS NULL OR checkout IS NULL OR checkout <= checkin

    -- A03. Bookings cannot point to a deleted or nonexistent room.
    UNION ALL SELECT 'A03 orphan room reference', b.id::text, concat('room=',b.room_id)
    FROM bookings b LEFT JOIN rooms r ON r.id=b.room_id WHERE r.id IS NULL

    -- A04. Join bookings back to a guest so operational follow-up has a valid profile.
    UNION ALL SELECT 'A04 orphan guest reference', b.id::text, concat('guest=',b.guest_id)
    FROM bookings b LEFT JOIN guests g ON g.id=b.guest_id WHERE g.id IS NULL

    -- A05. Reconcile every payment to a booking before revenue aggregation.
    UNION ALL SELECT 'A05 orphan payment', p.id::text, concat('booking=',p.booking_id)
    FROM payments p LEFT JOIN bookings b ON b.id=p.booking_id WHERE b.id IS NULL

    -- A06. Reconcile every message to an existing guest under the fixture's relationship rule.
    UNION ALL SELECT 'A06 orphan message', m.id::text, concat('guest=',m.guest_id)
    FROM messages m LEFT JOIN guests g ON g.id=m.guest_id WHERE g.id IS NULL

    -- A07. Detect room-number collisions even when the primary keys differ.
    UNION ALL SELECT 'A07 duplicate room number', string_agg(id::text,',' ORDER BY id), btrim(room_number)
    FROM rooms GROUP BY btrim(room_number) HAVING COUNT(*)>1

    -- A08. Flag rooms with missing or nonpositive nightly rates.
    UNION ALL SELECT 'A08 unusable rate', id::text, concat('rate=',COALESCE(price_per_night::text,'NULL'))
    FROM rooms WHERE price_per_night IS NULL OR price_per_night<=0

    -- A09. Detect likely duplicate guest profiles after normalizing email case and edge spaces.
    UNION ALL SELECT 'A09 duplicate guest email', string_agg(id::text,',' ORDER BY id), 'same normalized email'
    FROM guests WHERE NULLIF(btrim(email),'') IS NOT NULL
    GROUP BY lower(btrim(email)) HAVING COUNT(*)>1

    -- A10. Detect malformed addresses and missing contact data using a basic email shape check.
    UNION ALL SELECT 'A10 incomplete guest contact', id::text,
           concat_ws(', ', CASE WHEN email IS NULL OR email !~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
                     THEN 'missing or malformed email' END,
                     CASE WHEN NULLIF(btrim(phone),'') IS NULL THEN 'missing phone' END)
    FROM guests
    WHERE email IS NULL OR email !~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
       OR NULLIF(btrim(phone),'') IS NULL

    -- A11. Find booking status values outside the agreed canonical vocabulary.
    UNION ALL SELECT 'A11 noncanonical status', id::text, concat('status=',status)
    FROM bookings WHERE status IS NULL OR status NOT IN ('confirmed','cancelled','pending')

    -- A12. Identify records created after check-in using the supplied clock for context.
    UNION ALL SELECT 'A12 booking entered after check-in', id::text,
      concat('created=',created_at,', checkin=',checkin,', already created at cutoff=',created_at<TIMESTAMP '2026-03-01 00:00')
    FROM bookings WHERE created_at::date>checkin

    -- A13. Compare valid priced stays to nights times rate as a tariff-reconciliation heuristic.
    UNION ALL SELECT 'A13 tariff difference', b.id::text,
           concat('actual=',b.totalprice,', model=',(b.checkout-b.checkin)*r.price_per_night)
    FROM bookings b JOIN rooms r ON r.id=b.room_id
    WHERE b.checkout>b.checkin AND r.price_per_night>0
      AND b.totalprice IS DISTINCT FROM (b.checkout-b.checkin)*r.price_per_night

    -- A14. Find exactly duplicated payment entries for possible duplicate capture.
    UNION ALL SELECT 'A14 duplicate payment', string_agg(id::text,',' ORDER BY id),
           concat('booking=',booking_id,', amount=',amount,', status=',status)
    FROM payments GROUP BY booking_id, amount, kind, status, paid_at HAVING COUNT(*)>1

    -- A15. Reconcile captured charges minus captured refunds to booking totals and deposit flags.
    UNION ALL SELECT 'A15 settlement discrepancy', b.id::text,
           concat('net=',coalesce(p.captured_charge,0)-coalesce(p.captured_refund,0),
                  ', total=',b.totalprice,', depositpaid=',b.depositpaid)
    FROM bookings b LEFT JOIN pay p ON p.booking_id=b.id
    WHERE (b.depositpaid IS TRUE AND coalesce(p.captured_charge,0)-coalesce(p.captured_refund,0)<=0)
       OR (b.depositpaid IS FALSE AND coalesce(p.captured_charge,0)-coalesce(p.captured_refund,0)>0)
       OR coalesce(p.captured_charge,0)-coalesce(p.captured_refund,0)>b.totalprice

    -- A16. Surface cancelled bookings that retain a positive net capture for refund-policy review.
    UNION ALL SELECT 'A16 cancelled with net capture', b.id::text,
           concat('net=',coalesce(p.captured_charge,0)-coalesce(p.captured_refund,0))
    FROM bookings b JOIN pay p ON p.booking_id=b.id
    WHERE lower(b.status)='cancelled' AND coalesce(p.captured_charge,0)>coalesce(p.captured_refund,0)

    -- A17. Find payments earlier than their booking creation for chronology review.
    UNION ALL SELECT 'A17 payment predates booking', p.id::text,
           concat('booking=',b.id,', paid=',p.paid_at,', created=',b.created_at)
    FROM payments p JOIN bookings b ON b.id=p.booking_id WHERE p.paid_at<b.created_at

    -- A18. Detect overlapping reservations on separate room IDs that share one room number.
    UNION ALL SELECT 'A18 overlap across duplicate room IDs', concat(a.id,',',b.id),
           concat('room number=',r1.room_number,', room IDs=',a.room_id,',',b.room_id)
    FROM bookings a JOIN bookings b ON a.id<b.id AND a.room_id<>b.room_id
    JOIN rooms r1 ON a.room_id=r1.id JOIN rooms r2 ON b.room_id=r2.id
    WHERE btrim(r1.room_number)=btrim(r2.room_number)
      AND lower(a.status)='confirmed' AND lower(b.status)='confirmed'
      AND a.checkout>a.checkin AND b.checkout>b.checkin
      AND a.checkin<b.checkout AND b.checkin<a.checkout
)
SELECT audit, record_ids, detail FROM issues ORDER BY audit,record_ids;
