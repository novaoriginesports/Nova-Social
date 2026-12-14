-- Keep all NOVA post and Reel media private. Clients must use short-lived signed URLs.
update storage.buckets
set public = false
where id = 'nova-posts';
