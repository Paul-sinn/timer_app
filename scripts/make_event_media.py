# 앱 내 이벤트 미디어: 앱 속 그림(눈 덮인 밤 배경 + 크리스마스 캐릭터 + 앱과 같은 픽셀 눈)만으로 합성.
# 사용: python3 scripts/make_event_media.py images/inapp-event/christmas
# 카드엔 글자 없음(애플이 아래에 제목을 얹고 가장자리를 자른다). 상세는 글자 없는 판 + "Merry Christmas" 판(Galmuri11).
import glob, random, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = '/Users/singyeongha/Projects/timer_app/ios/Eggtimer'
A = f'{ROOT}/Assets.xcassets'
FONT = f'{ROOT}/Resources/Fonts/Galmuri11-Bold.ttf'
OUT = sys.argv[1]
PX = 4                      # 배경 픽셀 한 칸 = 4px (270x480 → 1080x1920)
SNOW = (0xF4, 0xF8, 0xFF)   # AppColor.snowflake

def load(name):
    return Image.open(glob.glob(f'{A}/{name}.imageset/*.png')[0]).convert('RGBA')

def place(canvas, name, height, cx, base_y):
    """알파 bbox 높이를 height로 맞추고, 발밑 가운데를 (cx, base_y)에 둔다."""
    im = load(name)
    im = im.crop(im.getchannel('A').getbbox())
    w = round(im.width * height / im.height)
    im = im.resize((w, height), Image.LANCZOS)
    canvas.alpha_composite(im, (round(cx - w / 2), round(base_y - height)))

def snow(canvas, count, seed):
    """SnowfallView와 같은 눈: 2~4pt 네모, 불투명도 0.45~0.75. 기기 3배율 ≈ 픽셀 격자에 맞춰 8·12px."""
    rng = random.Random(seed)
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(count):
        s = rng.choice((8, 8, 12))
        a = round(255 * (0.45 + 0.15 * (s / 4 - 2)))
        x = rng.randrange(0, canvas.width // PX) * PX
        y = rng.randrange(0, canvas.height // PX) * PX
        d.rectangle((x, y, x + s - 1, y + s - 1), fill=SNOW + (a,))
    canvas.alpha_composite(layer)

def pixel_text(canvas, text, scale, cy, color=(0xFF, 0xF1, 0xD6), shadow=(0x12, 0x1A, 0x38)):
    """Galmuri11을 원래 격자(12px — 11px로 그리면 글자가 찌그러진다)로 그린 뒤 정수배로 키워 픽셀이 또렷하게. 그림자 1칸."""
    font = ImageFont.truetype(FONT, 12)
    box = font.getbbox(text)
    w, h = box[2] - box[0] + 1, box[3] - box[1] + 1
    small = Image.new('RGBA', (w + 1, h + 1), (0, 0, 0, 0))
    d = ImageDraw.Draw(small)
    d.fontmode = '1'   # 안티에일리어싱 끔: 흐린 회색 칸이 같이 커져 뿌옇게 보였다
    d.text((1 - box[0], 1 - box[1]), text, font=font, fill=shadow + (255,))
    d.text((-box[0], -box[1]), text, font=font, fill=color + (255,))
    big = small.resize((small.width * scale, small.height * scale), Image.NEAREST)
    canvas.alpha_composite(big, ((canvas.width - big.width) // 2, cy - big.height // 2))

# 가로 카드 1920x1080: 와이드 배경(480x360) x4 → 위아래 잘라 1080. 산타 최종 진화 + 선물상자 하나, 달은 비워 둔다.
card = load('BackgroundSnowyNightWide').resize((1920, 1440), Image.NEAREST).crop((0, 200, 1920, 1280))
snow(card, 110, seed=2025)
ground = 860   # 아래 1/5은 애플이 제목 글자를 얹는 자리라 비워 둔다
place(card, 'SantaPenguinStage3Idle', 380, 760, ground)
place(card, 'giftbox_stage1',         330, 1110, ground - 6)
card.convert('RGB').save(f'{OUT}/event_card_1920x1080.png')
pixel_text(card, 'Merry Christmas', 8, 180)   # 달(y 300~) 위 하늘. 가장자리는 애플이 자를 수 있어 가운데
card.convert('RGB').save(f'{OUT}/event_card_1920x1080_text.png')

# 세로 상세 1080x1920: 세로 배경(270x480) x4. 선물상자 펭귄 + 북극여우.
page = load('BackgroundSnowyNight').resize((1080, 1920), Image.NEAREST)
snow(page, 90, seed=1225)
row = 1450   # 아래 1/4은 애플이 제목·설명을 얹는 자리
place(page, 'GiftBoxPenguinStage1Idle', 430, 340, row)
place(page, 'ArcticFoxStage2Idle',      410, 750, row - 10)
page.convert('RGB').save(f'{OUT}/event_page_1080x1920.png')
pixel_text(page, 'Merry Christmas', 6, 470)
page.convert('RGB').save(f'{OUT}/event_page_1080x1920_text.png')
print('ok')
