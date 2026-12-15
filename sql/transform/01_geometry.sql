ALTER TABLE ref.plans
ALTER COLUMN get_parking_geom TYPE geometry
USING ST_GeomFromText(get_parking_geom, 4326),

ALTER COLUMN set_parking_geom TYPE geometry
USING ST_GeomFromText(set_parking_geom, 4326),

ALTER COLUMN start_point_geom TYPE geometry
USING ST_GeomFromText(start_point_geom, 4326),

ALTER COLUMN entrance_point_geom TYPE geometry
USING ST_GeomFromText(entrance_point_geom, 4326),

ALTER COLUMN entrance_polygon TYPE geometry
USING ST_GeomFromText(entrance_polygon, 4326),

ALTER COLUMN end_geom TYPE geometry
USING ST_GeomFromText(end_geom, 4326),

ALTER COLUMN path_geom TYPE geometry
USING ST_GeomFromText(path_geom, 4326),

ALTER COLUMN internal_path TYPE geometry
USING ST_GeomFromText(internal_path, 4326);