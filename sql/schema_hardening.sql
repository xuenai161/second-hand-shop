-- 数据库结构优化脚本（MySQL 5.7）
-- 执行前请先备份数据库：cl27359140
-- 建议在低峰期执行

USE `cl27359140`;

-- 1) 购物车去重：同一用户同一商品只保留一条，数量累加到最小 id 记录
UPDATE cart c1
JOIN (
  SELECT userid, tablename, goodid, MIN(id) AS keep_id, SUM(IFNULL(buynumber, 1)) AS total_qty
  FROM cart
  GROUP BY userid, tablename, goodid
  HAVING COUNT(*) > 1
) d ON c1.id = d.keep_id
SET c1.buynumber = d.total_qty;

DELETE c
FROM cart c
JOIN (
  SELECT userid, tablename, goodid, MIN(id) AS keep_id
  FROM cart
  GROUP BY userid, tablename, goodid
  HAVING COUNT(*) > 1
) d ON c.userid = d.userid
   AND c.tablename = d.tablename
   AND c.goodid = d.goodid
   AND c.id <> d.keep_id;

-- 2) 地址：单用户只能有一个默认地址（“是”）
UPDATE address a
JOIN (
  SELECT userid, MIN(id) AS keep_id
  FROM address
  WHERE isdefault = '是'
  GROUP BY userid
  HAVING COUNT(*) > 1
) d ON a.userid = d.userid
SET a.isdefault = '否'
WHERE a.id <> d.keep_id
  AND a.isdefault = '是';

-- 3) 商品库存和价格兜底（避免负库存、空库存）
UPDATE shangpinxinxi SET alllimittimes = 0 WHERE alllimittimes IS NULL OR alllimittimes < 0;
UPDATE shangpinxinxi SET onelimittimes = 0 WHERE onelimittimes IS NULL OR onelimittimes < 0;
UPDATE shangpinxinxi SET price = 0 WHERE price IS NULL OR price < 0;

-- 4) 订单金额兜底
UPDATE orders SET buynumber = 1 WHERE buynumber IS NULL OR buynumber <= 0;
UPDATE orders SET price = 0 WHERE price IS NULL OR price < 0;
UPDATE orders SET total = IFNULL(price, 0) * IFNULL(buynumber, 1) WHERE total IS NULL OR total < 0;
UPDATE orders SET discountprice = IFNULL(price, 0) WHERE discountprice IS NULL OR discountprice < 0;
UPDATE orders SET discounttotal = IFNULL(total, 0) WHERE discounttotal IS NULL OR discounttotal < 0;

-- 5) 强化索引（若索引已存在会报错，请按错误提示跳过对应语句）
CREATE INDEX idx_orders_user_status_addtime ON orders(userid, status, addtime);
CREATE INDEX idx_orders_user_goodid ON orders(userid, goodid);
CREATE INDEX idx_cart_user_good ON cart(userid, tablename, goodid);
CREATE INDEX idx_storeup_user_tab_ref_type ON storeup(userid, tablename, refid, type);
CREATE INDEX idx_product_type_price_addtime ON shangpinxinxi(shangpinleixing, price, addtime);
CREATE INDEX idx_address_user_default ON address(userid, isdefault);

-- 6) 唯一约束（执行前确保第 1 步已成功）
ALTER TABLE cart ADD UNIQUE KEY uk_cart_user_good(userid, tablename, goodid);

-- 7) 外键约束（需要先确保脏数据已清理）
-- 7.1) 清理孤儿数据：子表中引用了不存在的用户/商品
DELETE a
FROM address a
LEFT JOIN yonghu y ON a.userid = y.id
WHERE y.id IS NULL;

DELETE c
FROM cart c
LEFT JOIN yonghu y ON c.userid = y.id
WHERE y.id IS NULL;

DELETE c
FROM cart c
LEFT JOIN shangpinxinxi s ON c.goodid = s.id
WHERE s.id IS NULL;

DELETE o
FROM orders o
LEFT JOIN yonghu y ON o.userid = y.id
WHERE y.id IS NULL;

DELETE o
FROM orders o
LEFT JOIN shangpinxinxi s ON o.goodid = s.id
WHERE s.id IS NULL;

DELETE s
FROM storeup s
LEFT JOIN yonghu y ON s.userid = y.id
WHERE y.id IS NULL;

-- 7.2) 再添加外键约束
ALTER TABLE address
  ADD CONSTRAINT fk_address_userid
  FOREIGN KEY (userid) REFERENCES yonghu(id)
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE cart
  ADD CONSTRAINT fk_cart_userid
  FOREIGN KEY (userid) REFERENCES yonghu(id)
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE cart
  ADD CONSTRAINT fk_cart_goodid
  FOREIGN KEY (goodid) REFERENCES shangpinxinxi(id)
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE orders
  ADD CONSTRAINT fk_orders_userid
  FOREIGN KEY (userid) REFERENCES yonghu(id)
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE orders
  ADD CONSTRAINT fk_orders_goodid
  FOREIGN KEY (goodid) REFERENCES shangpinxinxi(id)
  ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE storeup
  ADD CONSTRAINT fk_storeup_userid
  FOREIGN KEY (userid) REFERENCES yonghu(id)
  ON DELETE CASCADE ON UPDATE CASCADE;

-- 8) 统一图片字段到本地存在文件（避免前端 404）
-- 注意：请确保以下两个文件真实存在于后端读取目录（通常是项目根目录的 file/）
-- file/1773852636183.jpg
-- file/1773852592063.jpg
UPDATE shangpinxinxi
SET shangpintupian = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE shangpintupian IS NULL
   OR shangpintupian = ''
   OR shangpintupian LIKE 'file/shangpinxinxiShangpintupian%';

UPDATE orders
SET picture = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE picture IS NULL
   OR picture = ''
   OR picture LIKE 'file/shangpinxinxiShangpintupian%';

UPDATE cart
SET picture = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE picture IS NULL
   OR picture = ''
   OR picture LIKE 'file/shangpinxinxiShangpintupian%';

UPDATE storeup
SET picture = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE picture IS NULL
   OR picture = ''
   OR picture LIKE 'file/shangpinxinxiShangpintupian%';

UPDATE yonghu
SET touxiang = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE touxiang IS NULL
   OR touxiang = ''
   OR touxiang LIKE 'file/yonghuTouxiang%';

UPDATE config
SET value = CASE WHEN MOD(id, 2) = 0
  THEN 'file/1773852636183.jpg'
  ELSE 'file/1773852592063.jpg' END
WHERE name LIKE 'swiper%';
