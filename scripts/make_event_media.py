# 앱 내 이벤트 미디어: 앱 속 그림(눈 덮인 밤 배경 + 크리스마스 캐릭터)만으로 합성. 글자·로고·테두리 없음(애플 지침).
# 사용: python3 scripts/make_event_media.py images/inapp-event/christmas
import glob, sys
from PIL import Image
A = '/Users/singyeongha/Projects/timer_app/ios/Eggtimer/Assets.xcassets'
OUT = sys.argv[1]

def load(name):
    return Image.open(glob.glob(f'{A}/{name}.imageset/*.png')[0]).convert('RGBA')

def trimmed(name):
    im = load(name)
    return im.crop(im.getchannel('A').getbbox())

def place(canvas, name, height, cx, base_y, flip=False):
    """알파 bbox 높이를 height로 맞추고, 발밑 가운데를 (cx, base_y)에 둔다."""
    im = trimmed(name)
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    w = round(im.width * height / im.height)
    im = im.resize((w, height), Image.LANCZOS)
    canvas.alpha_composite(im, (round(cx - w / 2), round(base_y - height)))

# 가로 카드 1920x1080: 와이드 배경(480x360) x4 = 1920x1440 → 위아래 잘라 1080(달과 눈밭을 남긴다).
bg = load('BackgroundSnowyNightWide').resize((1920, 1440), Image.NEAREST)
card = bg.crop((0, 200, 1920, 1280)).convert('RGBA')
ground = 860   # 아래 1/5은 애플이 제목 글자를 얹는 자리라 비워 둔다
place(card, 'SnowmanSlimeStage2Idle',   250, 230,  ground - 20)
place(card, 'SantaPenguinStage2Idle',   390, 480,  ground)
place(card, 'giftbox_stage6',           340, 800,  ground - 10)
place(card, 'PolarBearStage3Idle',      440, 1110, ground)   # 달(x 1300~1560)을 가리지 않게
place(card, 'ArcticFoxStage2Idle',      270, 1420, ground - 15)
card.convert('RGB').save(f'{OUT}/event_card_1920x1080.png')

# 세로 상세 1080x1920: 세로 배경(270x480) x4 = 정확히 1080x1920.
bg = load('BackgroundSnowyNight').resize((1080, 1920), Image.NEAREST)
page = bg.convert('RGBA')
row, front = 1560, 1730   # 눈밭 위 한 줄 + 앞줄 작은 친구 둘. 맨 아래는 제목 글자 자리.
place(page, 'SantaPenguinStage2Idle',   330, 240, row)
place(page, 'giftbox_stage6',           280, 545, row - 10)
place(page, 'PolarBearStage3Idle',      370, 845, row)
place(page, 'SnowmanSlimeStage2Idle',   170, 380, front)
place(page, 'ArcticFoxStage2Idle',      190, 710, front)
page.convert('RGB').save(f'{OUT}/event_page_1080x1920.png')
print('ok')
