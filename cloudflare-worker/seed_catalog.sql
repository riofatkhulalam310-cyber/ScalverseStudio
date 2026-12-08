INSERT OR IGNORE INTO roles (id, name, display_name) VALUES
  (1, 'super_admin', 'Owner / Super Admin'),
  (2, 'admin', 'Store Admin'),
  (3, 'customer', 'Customer');

INSERT OR IGNORE INTO categories (id, name, slug, description, is_active) VALUES
  (1, 'Scale Figures', 'scale-figures', '1/4, 1/7, and 1/8 high-detail painted statue figures.', 1),
  (2, 'Action Figures', 'action-figures', 'Fully articulated poseable anime & mecha figures.', 1),
  (3, 'Nendoroid', 'nendoroid', 'Chibi-style collectibles with interchangeable faceplates & parts.', 1),
  (4, 'Diecast', 'diecast', 'Precision alloy vehicles, mecha frames, and scale diecast models.', 1),
  (5, 'Miniature Diorama', 'miniature-diorama', 'Handcrafted dark-lit miniature environments and display scenes.', 1),
  (6, 'Custom Miniature', 'custom-miniature', 'Bespoke resin-printed and hand-painted studio collectibles.', 1),
  (7, 'Merchandise', 'merchandise', 'Official acrylic stands, keychains, and collector accessories.', 1);

INSERT OR IGNORE INTO products (id, category_id, name, slug, sku, series, manufacturer, scale, product_type, description, price, compare_at_price, stock, sales_count, low_stock_threshold, is_featured, is_active) VALUES
  (1, 1, 'Itachi Uchiha — Akatsuki Ver. 1/7 Scale', 'itachi-uchiha-akatsuki-ver-1-7', 'SVS-ITACHI-1-7', 'Naruto Shippuden', 'ScaleVerse Premier', '1/7', 'anime_figure', 'Collector-grade 1/7 scale statue of Itachi Uchiha in his flowing Akatsuki cloak atop a weathered stone pillar with crow swarm accents.', 850000, 1000000, 12, 148, 5, 1, 1),
  (2, 1, 'Uzumaki Naruto — Sage Mode 1/7 Scale', 'uzumaki-naruto-sage-mode-1-7', 'SVS-NARUTO-SAGE', 'Naruto Shippuden', 'Bandai Spirits', '1/7', 'anime_figure', 'Dynamic Sage Mode Naruto wearing the crimson-and-black haori cloak with scroll and Rasenshuriken energy sculpting.', 900000, 1100000, 16, 132, 5, 1, 1),
  (3, 1, 'Monkey D. Luffy — Gear 5 Collectible', 'monkey-d-luffy-gear-5', 'SVS-LUFFY-G5', 'One Piece', 'Megahouse', '1/8', 'anime_figure', 'Iconic Gear 5 Luffy perched amidst swirling white cloud effects with translucent lightning highlights and matte finish.', 950000, 1200000, 9, 189, 5, 1, 1),
  (4, 1, 'Son Goku — Ultra Instinct Studio Edition', 'son-goku-ultra-instinct', 'SVS-GOKU-UI', 'Dragon Ball Super', 'Bandai Spirits', '1/7', 'anime_figure', 'Ultra Instinct Goku sculpted with silver-sheen hair, battle-worn gi, and translucent aura ring base.', 1100000, 1400000, 7, 164, 5, 1, 1),
  (5, 1, 'Rem — Re:Zero Starting Life in Another World 1/7 Scale', 'rem-rezero-1-7-scale', 'GSC-REM-1-7', 'Re:Zero − Starting Life in Another World', 'Good Smile Company', '1/7', 'anime_figure', 'A breathtaking 1/7 scale painted figure of Rem in her iconic maid outfit, standing approximately 23 cm tall.', 1850000, 2100000, 15, 74, 5, 0, 1),
  (6, 1, 'Makima — Chainsaw Man 1/7 Scale Figure', 'makima-chainsaw-man-1-7-scale', 'GSC-MAKIMA-1-7', 'Chainsaw Man', 'Good Smile Company', '1/7', 'anime_figure', 'Control Devil in her signature business attire with detailed ringed eyes and flowing auburn hair.', 2150000, NULL, 8, 91, 5, 0, 1),
  (7, 3, 'Levi Ackerman — Attack on Titan Nendoroid', 'levi-attack-on-titan-nendoroid', 'GSC-LEVI-NENDO', 'Attack on Titan', 'Good Smile Company', 'Non-scale (Nendoroid)', 'miniature_toy', 'Humanity''s Strongest Soldier in Nendoroid form with dual blades and cloak parts.', 750000, 840000, 30, 112, 5, 0, 1),
  (8, 3, 'Zero Two — Darling in the FranXX Nendoroid', 'zero-two-darling-nendoroid', 'GSC-02-NENDO', 'Darling in the FranXX', 'Good Smile Company', 'Non-scale (Nendoroid)', 'miniature_toy', 'Zero Two in her iconic pilot suit with 3 faceplates and diorama stand.', 720000, NULL, 4, 85, 5, 0, 1),
  (9, 2, 'Gojo Satoru — Jujutsu Kaisen SH Figuarts', 'gojo-jujutsu-kaisen-sh-figuarts', 'BAN-GOJO-SHF', 'Jujutsu Kaisen', 'Bandai Spirits', '1/12', 'action_figure', 'Fully articulated Gojo Satoru with Infinity effect parts and interchangeable head sculpts.', 980000, 1120000, 12, 120, 5, 0, 1),
  (10, 4, 'RX-78-2 Gundam — Chogokin Alloy Diecast 1/100', 'rx-78-2-chogokin-diecast', 'SVS-DIECAST-RX78', 'Mobile Suit Gundam', 'Bandai Tamashii Nations', '1/100', 'diecast', 'Heavyweight diecast internal frame with LED visor illumination and metallic titanium weathering.', 2450000, 2750000, 6, 53, 5, 0, 1),
  (11, 5, 'Crimson Shrine Torii — 1/7 LED Display Diorama', 'crimson-shrine-torii-diorama', 'SVS-DIO-TORII', 'ScaleVerse Environments', 'ScaleVerse Studio', '1/7', 'diorama', 'Hand-weathered stone shrine steps, crimson Torii gate, and warm USB-C lantern LEDs built for 1/7 anime figures.', 680000, 790000, 10, 67, 5, 0, 1),
  (12, 6, 'Bespoke Resin Bust — Custom Painted Edition', 'bespoke-resin-bust-custom', 'SVS-CUST-BUST', 'ScaleVerse Custom Lab', 'ScaleVerse Studio', '1/6', 'custom_miniature', '8K resin-printed character bust finished by hand with studio acrylic shading and obsidian plaque.', 1350000, NULL, 5, 39, 5, 0, 1);

INSERT OR IGNORE INTO product_images (id, product_id, image_url, is_primary, sort_order) VALUES
  (1, 1, '/images/scaleverse/figure_itachi.jpg', 1, 0),
  (2, 2, '/images/scaleverse/figure_naruto.jpg', 1, 0),
  (3, 3, '/images/scaleverse/figure_luffy.jpg', 1, 0),
  (4, 4, '/images/scaleverse/figure_goku.jpg', 1, 0),
  (5, 5, '/images/scaleverse/diorama_package.jpg', 1, 0),
  (6, 6, '/images/scaleverse/community_promo.jpg', 1, 0),
  (7, 7, '/images/scaleverse/rental_miniature.jpg', 1, 0),
  (8, 8, '/images/scaleverse/diorama_package.jpg', 1, 0),
  (9, 9, '/images/scaleverse/hero_anime_banner.jpg', 1, 0),
  (10, 10, '/images/scaleverse/rental_miniature.jpg', 1, 0),
  (11, 11, '/images/scaleverse/diorama_package.jpg', 1, 0),
  (12, 12, '/images/scaleverse/community_promo.jpg', 1, 0);

INSERT OR IGNORE INTO packages (id, category_id, name, slug, sku, package_type, description, image_url, price, compare_at_price, stock, availability_status, preorder_estimate, is_featured, is_active) VALUES
  (1, 5, 'Itachi Akatsuki + Crimson Shrine Diorama Base', 'itachi-akatsuki-crimson-shrine-bundle', 'PKG-ITACHI-SHRINE', 'character_diorama', 'Complete collector centerpiece combining the 1/7 Itachi Uchiha Akatsuki statue with our hand-weathered LED Torii shrine diorama base.', '/images/scaleverse/diorama_package.jpg', 1390000, 1680000, 7, 'ready_stock', NULL, 1, 1),
  (2, 5, 'Gojo Satoru + Shibuya Station Room Set', 'gojo-shibuya-room-set', 'PKG-GOJO-SHIBUYA', 'figure_room_set', 'Articulated Gojo Satoru paired with an architectural Shibuya subway platform room box featuring magnetic walls and cold-white LED strips.', '/images/scaleverse/hero_anime_banner.jpg', 1650000, 1950000, 5, 'ready_stock', NULL, 1, 1),
  (3, 5, 'Night Vigilante + Metro City Rooftop Diorama', 'vigilante-metro-city-diorama', 'PKG-HERO-CITY', 'superhero_city', 'Urban vigilante figure perched atop a 1/12 brick rooftop diorama complete with neon billboard, AC unit, and weathered water tower.', '/images/scaleverse/rental_miniature.jpg', 1780000, 2100000, 4, 'ready_stock', NULL, 1, 1),
  (4, 1, 'Luffy Gear 5 + Cloud Acrylic Display Base', 'luffy-gear-5-display-base', 'PKG-LUFFY-BASE', 'character_display_base', 'Gear 5 Luffy figure bundled with an engraved black acrylic & illuminated cloud display pedestal and dustproof cover.', '/images/scaleverse/figure_luffy.jpg', 1290000, 1500000, 10, 'pre_order', 'Est. Shipping Q1 2027', 1, 1),
  (5, 5, 'Custom 1/7 Character + Bespoke Environment Studio', 'custom-figure-bespoke-environment', 'PKG-CUSTOM-ENV', 'custom_bundle', 'Commissioned 1/7 custom resin character matched with a custom-built terrain environment crafted to your scene brief.', '/images/scaleverse/community_promo.jpg', 2850000, NULL, 3, 'pre_order', '21–30 Production Days', 0, 1);

INSERT OR IGNORE INTO package_components (id, package_id, product_id, component_name, component_type, quantity) VALUES
  (1, 1, 1, 'Itachi Uchiha 1/7 Akatsuki Statue', 'figure', 1),
  (2, 1, NULL, 'Crimson Shrine Torii Diorama Base (LED)', 'diorama_base', 1),
  (3, 1, NULL, 'Akatsuki Metal Nameplate', 'accessory', 1),
  (4, 2, 9, 'Gojo Satoru SH Figuarts 1/12', 'figure', 1),
  (5, 2, NULL, 'Shibuya Subway Architectural Room Set', 'room_set', 1),
  (6, 2, NULL, 'Infinity Domain Effect Backdrop', 'effect', 1),
  (7, 3, NULL, 'Midnight Vigilante 1/12 Poseable Figure', 'figure', 1),
  (8, 3, NULL, 'Metro City Rooftop Neon Diorama', 'city_diorama', 1),
  (9, 3, NULL, 'USB-C Micro Streetlight Kit', 'lighting', 1),
  (10, 4, 3, 'Monkey D. Luffy Gear 5 Figure', 'figure', 1),
  (11, 4, NULL, 'Engraved Obsidian Acrylic Display Base', 'display_base', 1),
  (12, 5, NULL, 'Custom 8K Resin 1/7 Character Sculpt', 'custom_figure', 1),
  (13, 5, NULL, 'Custom Terrain & Environment Case', 'custom_environment', 1);

INSERT OR IGNORE INTO rental_items (id, category_id, name, slug, sku, series, scale, description, image_url, daily_rate, deposit_amount, total_units, is_featured, is_active) VALUES
  (1, 1, 'Itachi Uchiha 1/4 Museum Polystone Statue', 'rental-itachi-1-4-museum-statue', 'RNT-ITACHI-1-4', 'Naruto Shippuden', '1/4', 'Museum-scale polystone statue ideal for anime conventions, studio photography, and boutique showcase events. Includes flight case.', '/images/scaleverse/hero_anime_banner.jpg', 175000, 500000, 2, 1, 1),
  (2, 4, 'RX-78-2 Chogokin Metal Structure Display Unit', 'rental-rx78-chogokin-display', 'RNT-RX78-CHOGOKIN', 'Mobile Suit Gundam', '1/60', 'Precision metal mecha collectible with powered hangar bay lighting for product shoots, exhibitions, and collector previews.', '/images/scaleverse/rental_miniature.jpg', 220000, 750000, 2, 1, 1),
  (3, 5, 'Shibuya Cyberpunk Alley 1/12 Photo Diorama', 'rental-shibuya-cyberpunk-diorama', 'RNT-DIO-CYBER', 'ScaleVerse Photo Studio', '1/12', 'Modular 1/12 photo diorama with dual-zone RGB neon signage, wet asphalt textures, and removable walls for action figure shoots.', '/images/scaleverse/diorama_package.jpg', 110000, 250000, 3, 1, 1),
  (4, 1, 'Son Goku Ultra Instinct 1/6 Diorama Resin', 'rental-goku-ui-1-6-resin', 'RNT-GOKU-1-6', 'Dragon Ball Super', '1/6', 'Heavyweight resin display statue with illuminated Tournament of Power rock base for event booths and content creators.', '/images/scaleverse/figure_goku.jpg', 150000, 400000, 2, 0, 1);

INSERT OR IGNORE INTO coupons (id, code, title, discount_type, discount_value, min_order_amount, max_discount_amount, usage_limit, used_count, is_active) VALUES
  (1, 'SCALEVERSENEW', 'Diskon 10% Kolektor Baru (Maks. Rp 150.000)', 'percent', 10, 300000, 150000, 500, 0, 1),
  (2, 'DIORAMA50', 'Potongan Rp 50.000 Min. Belanja Rp 500.000', 'fixed', 50000, 500000, NULL, 300, 0, 1),
  (3, 'COLLECTOR100', 'Potongan Rp 100.000 Min. Belanja Rp 1.000.000', 'fixed', 100000, 1000000, NULL, 200, 0, 1);

INSERT OR IGNORE INTO product_reviews (id, product_id, user_id, reviewer_name, rating, comment, is_verified_purchase) VALUES
  (1, 1, 4, 'Raka Pratama', 5, 'Cat jubah Akatsuki rapi banget, detail gagak & batu pilarnya tajam. Packing double box super aman!', 1),
  (2, 1, 4, 'Nadia Putri', 5, 'Skala 1/7 proporsinya mantap buat pajangan studio foto.', 1),
  (3, 2, 4, 'Dimas Ardi', 5, 'Efek Rasenshuriken tembus cahayanya keren pas kena lampu lemari display.', 1),
  (4, 3, 4, 'Kenji Wijaya', 5, 'Pose Gear 5 ikonik, finishing matte-nya halus tanpa cacat.', 1),
  (5, 4, 4, 'Fajar Nugroho', 4, 'Aura ring base-nya kokoh, pengiriman cepat sampai tujuan.', 1);
