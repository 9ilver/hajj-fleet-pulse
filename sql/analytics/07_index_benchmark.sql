-- Run in a dedicated psql -X -q session. stdout is a single CSV.
-- Stop ingestion first. The table is exclusively locked until ROLLBACK.
\set ON_ERROR_STOP on
\set QUIET on
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '15min';
LOCK TABLE silver.position IN ACCESS EXCLUSIVE MODE;
SELECT count(*) AS original_count FROM silver.position \gset
ALTER TABLE silver.position
 DROP CONSTRAINT position_b_id_run_no_sim_ts_key,
 DROP CONSTRAINT position_pkey;

CREATE TEMP TABLE measurements (
 test_name text, indexed boolean, trial integer, elapsed_ms numeric,
 build_ms numeric, index_bytes bigint, index_used boolean, plan jsonb,
 PRIMARY KEY(test_name,indexed,trial)
);

DO $bench$
DECLARE
 q record;
 phase integer;
 i integer;
 started timestamptz;
 build numeric;
 bytes bigint;
 doc jsonb;
BEGIN
 IF EXISTS (SELECT FROM pg_index WHERE indrelid='silver.position'::regclass) THEN
   RAISE EXCEPTION 'Unexpected indexes remain on silver.position. Check baseline.';
 END IF;
 FOR q IN SELECT * FROM (VALUES
 ('1_bus','idx_position_bus_run_time',
  'USING btree (b_id, run_no, sim_ts)',
  'SELECT * FROM silver.position WHERE b_id=100005 AND run_no=6 ORDER BY sim_ts'),
 ('2_spatial','idx_position_geom_utm',
  'USING gist (ST_Transform(geom, 32637))',
  'SELECT DISTINCT b_id FROM silver.position WHERE ST_DWithin(
     ST_Transform(geom,32637),
     ST_SetSRID(ST_MakePoint(602747.299294014,2358941.820093016),32637),200)'),
 ('3_speed','idx_position_speed',
  'USING btree (sp)',
  'SELECT b_id, COUNT(*) AS total_reports FROM silver.position WHERE sp>5 GROUP BY b_id')
 ) AS cases(label,idx,definition,query_sql)
 LOOP
   build := NULL;
   bytes := NULL;
   FOR phase IN 0..1 LOOP
     RAISE NOTICE '%: %', q.label, CASE WHEN phase=0 THEN 'baseline' ELSE 'indexed' END;
     IF phase=1 THEN
       started := clock_timestamp();
       EXECUTE format('CREATE INDEX %I ON silver.position %s',q.idx,q.definition);
       build := round(extract(epoch FROM clock_timestamp()-started)::numeric*1000,3);
       bytes := pg_relation_size(format('silver.%I',q.idx)::regclass);
     END IF;
     FOR i IN 0..5 LOOP
       EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || q.query_sql INTO doc;
       doc := doc->0;
       IF (doc#>>'{Plan,Actual Rows}')::bigint=0 THEN
         RAISE EXCEPTION 'Empty result for %. Check inputs.', q.label;
       END IF;
       IF i>0 THEN
         INSERT INTO measurements VALUES
           (q.label,phase=1,i,(doc->>'Execution Time')::numeric,build,bytes,
            strpos(doc::text,q.idx)>0,doc);
       END IF;
     END LOOP;
     IF phase=1 THEN
       EXECUTE format('DROP INDEX silver.%I',q.idx);
     END IF;
   END LOOP;
 END LOOP;
END
$bench$;

-- COPY streams the measured trials to the client before the rollback.
COPY (
 WITH med AS (
   SELECT test_name,indexed,(array_agg(elapsed_ms ORDER BY elapsed_ms))[3] AS median_ms
   FROM measurements GROUP BY test_name,indexed
 ), pairs AS (
   SELECT a.test_name,a.median_ms AS before_ms,b.median_ms AS after_ms
   FROM med a JOIN med b USING(test_name) WHERE NOT a.indexed AND b.indexed
 )
 SELECT test_name,CASE WHEN indexed THEN 'after' ELSE 'before' END AS condition,
 trial,elapsed_ms,before_ms,after_ms,
 round(100*(before_ms-after_ms)/nullif(before_ms,0),2) AS improvement_pct,
 build_ms,index_bytes,index_used,
 plan#>>'{Plan,Actual Rows}' AS result_rows,
 plan#>>'{Plan,Shared Hit Blocks}' AS shared_hits,
 plan#>>'{Plan,Shared Read Blocks}' AS shared_reads,
 plan->>'Planning Time' AS planning_ms,
 :original_count AS source_rows,plan AS plan_json
 FROM measurements JOIN pairs USING(test_name)
 ORDER BY test_name,indexed,trial
) TO STDOUT WITH (FORMAT CSV,HEADER TRUE);
ROLLBACK;

SELECT count(*)=:original_count AND
 (SELECT count(*)=2 FROM pg_constraint WHERE conrelid='silver.position'::regclass
  AND conname IN ('position_b_id_run_no_sim_ts_key','position_pkey'))
 AS restored FROM silver.position \gset
\if :restored
 \warn ROLLBACK verified. Original constraints present. Rows: :original_count
\else
 \warn Check row count and constraints before using results.
 SELECT 1/0;
\endif
