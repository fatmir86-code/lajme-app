-- 008: Add 12 verified Albanian-language RSS sources (all provide images via RSS or og:image) (tested 2026-12-12: HTTP 200,
-- valid XML, Albanian headlines with pubDate; 12/13 published within the last ~1h,
-- Diaspora Shqiptare publishes every ~3 days).
-- Idempotent: safe to run multiple times. Does not require UNIQUE(url).
-- Also repairs Zëri (old /rss feed was broken) and re-activates Insajderi.

BEGIN;

WITH new_sources(name, url, rss_url, country) AS (
    VALUES
        -- Kosovo (XK, shown as KS in the app)
        ('KosovaPress',         'https://kosovapress.com',      'https://kosovapress.com/feed/',      'XK'),
        ('Zëri',                'https://zeri.info',            'https://zeri.info/feed/',            'XK'),
        ('Radio Evropa e Lirë', 'https://www.evropaelire.org',  'https://www.evropaelire.org/api/',   'XK'),
        ('Insajderi',           'https://insajderi.org',        'https://insajderi.org/feed/',        'XK'),
        ('Gazeta Sinjali',      'https://sinjali.com',          'https://sinjali.com/feed/',          'XK'),
        ('Ekonomia Online',     'https://ekonomiaonline.com',   'https://ekonomiaonline.com/feed/',   'XK'),
        ('Paparaci',            'https://paparaci.com',         'https://paparaci.com/feed/',         'XK'),
        -- Albania (AL)
        ('TV Klan',             'https://tvklan.al',            'https://tvklan.al/feeds/rss.xml',    'AL'),
        ('Vizion Plus',         'https://www.vizionplus.tv',    'https://www.vizionplus.tv/feed/',    'AL'),
        -- North Macedonia (MK)
        ('Lajmpress',           'https://lajmpress.org',        'https://lajmpress.org/feed/',        'MK'),
        ('Zhurnal.mk',          'https://zhurnal.mk',           'https://zhurnal.mk/feed/',           'MK'),
        -- Diaspora (CH)
        ('Diaspora Shqiptare',  'https://diasporashqiptare.al', 'https://diasporashqiptare.al/feed/', 'CH')
),
updated AS (
    UPDATE public.sources s
    SET rss_url = n.rss_url,
        name = n.name,
        country = n.country,
        is_active = true
    FROM new_sources n
    WHERE s.url = n.url
    RETURNING s.url
)
INSERT INTO public.sources (name, url, rss_url, logo_url, country, is_active)
SELECT n.name, n.url, n.rss_url, NULL, n.country, true
FROM new_sources n
WHERE NOT EXISTS (SELECT 1 FROM public.sources s WHERE s.url = n.url)
  AND NOT EXISTS (SELECT 1 FROM updated u WHERE u.url = n.url);

COMMIT;

-- Not added (blocked / no usable feed as of 2026-12-12):
-- INA Online (valid feed, but neither RSS nor article pages provide any image)
-- Nacionale, Monitor.al, A2 CNN, Gazeta Tema, Ora News, Dosja.al, CNA.al (Cloudflare 403)
-- Periskopi, Syri.net, Lapsi.al (404), Koha.mk (0 items), Illyria Press (404)
-- Demokracia.com (RSS 403; open WP JSON API could be added later via poll-rss support)
