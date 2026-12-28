-- Q01
SELECT j.commit.collection AS event, count(*) AS count FROM bluesky GROUP BY event ORDER BY count DESC, event;
-- Q02
SELECT j.commit.collection AS event, count(*) AS count, count(DISTINCT j.did) AS users FROM bluesky WHERE j.kind = 'commit' AND j.commit.operation = 'create' GROUP BY event ORDER BY count DESC, event;
-- Q03
SELECT j.commit.collection AS event, extract(HOUR FROM to_timestamp(j.time_us::BIGINT / 1000000)) AS hour_of_day, count(*) AS count FROM bluesky WHERE j.kind = 'commit' AND j.commit.operation = 'create' AND j.commit.collection IN ('app.bsky.feed.post', 'app.bsky.feed.repost', 'app.bsky.feed.like') GROUP BY event, hour_of_day ORDER BY hour_of_day, event;
-- Q04
SELECT j.did::VARCHAR AS user_id, to_timestamp(min(j.time_us::BIGINT) / 1000000) AS first_post FROM bluesky WHERE j.kind = 'commit' AND j.commit.operation = 'create' AND j.commit.collection = 'app.bsky.feed.post' GROUP BY user_id ORDER BY first_post, user_id LIMIT 3;
-- Q05
SELECT j.did::VARCHAR AS user_id, max(j.time_us::BIGINT) / 1000 - min(j.time_us::BIGINT) / 1000 AS activity_ms FROM bluesky WHERE j.kind = 'commit' AND j.commit.operation = 'create' AND j.commit.collection = 'app.bsky.feed.post' GROUP BY user_id ORDER BY activity_ms DESC, user_id LIMIT 3;
