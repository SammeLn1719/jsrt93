ALTER TABLE books ADD COLUMN IF NOT EXISTS image_url VARCHAR(1000);

UPDATE books SET image_url = 'https://s3-goods.ozstatic.by/2000/475/146/101/101146475_0.jpg' WHERE title = 'Война и мир';
UPDATE books SET image_url = 'https://s5-goods.ozstatic.by/2000/449/348/10/10348449_0.jpg' WHERE title = '1984';
