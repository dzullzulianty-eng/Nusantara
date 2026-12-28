# aset UI dari rancangan menu: latar, plat tombol, ikon, slogan, dan 9-patch HUD
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, cv2, sys
src = Image.open(sys.argv[1] if len(sys.argv) > 1 else "art/rancangan_menu.png").convert("RGB")
a = np.array(src); m = np.zeros(a.shape[:2], np.uint8)
for y0, y1 in [(328,436),(438,526),(522,610),(605,693),(688,776),(771,860)]: m[y0:y1, 1163:1655] = 255
bg = Image.fromarray(cv2.inpaint(a, m, 9, cv2.INPAINT_TELEA))
soft = bg.filter(ImageFilter.GaussianBlur(5))
bg.paste(soft, (0,0), Image.fromarray(m).filter(ImageFilter.GaussianBlur(6)))
bg.save("art/menu_bg.png", optimize=True)
bg.filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v*0.8)).save("art/menu_blur.png", optimize=True)

def mask(w, h, tip):
    big = Image.new("L", (w*4, h*4), 0)
    ImageDraw.Draw(big).polygon([(0,h*2),(tip*4,0),((w-tip)*4,0),(w*4,h*2),((w-tip)*4,h*4),(tip*4,h*4)], fill=255)
    return big.resize((w, h), Image.LANCZOS)

def plate(name, box, clean, height):
    b = src.crop(box); w, h = b.size; x = box[0]
    out = Image.new("RGB", (55+120+80, h))
    out.paste(b.crop((0,0,55,h)), (0,0))
    out.paste(src.crop((clean, box[1], clean+12, box[3])).resize((120,h)), (55,0))
    out.paste(b.crop((w-80,0,w,h)), (175,0))
    out.putalpha(mask(255, h, 30))
    out.resize((round(255*height/h), height), Image.LANCZOS).save("art/ui/%s.png" % name)
plate("plat_merah", (1170,336,1645,428), 1318, 70)
plate("plat_gelap", (1183,444,1635,520), 1315, 58)

for n, box in {"pedang":(1228,344,1302,418), "benteng":(1243,453,1297,510), "peta":(1236,540,1304,592),
               "piala":(1243,622,1295,678), "gerigi":(1243,704,1299,758), "pintu":(1248,787,1299,838)}.items():
    c = np.array(src.crop(box)).astype(float)
    alpha = np.clip((c[:,:,1]-70)*3, 0, 255)
    Image.fromarray(np.dstack([c, alpha]).astype(np.uint8), "RGBA").save("art/ui/ik_%s.png" % n)

s = src.crop((10,784,508,906)).convert("RGBA"); s.putalpha(mask(498,122,42)); s.save("art/ui/slogan.png")

GOLD, DARK = (214,170,82), (96,62,26)
def frame(name, size, top, bottom, cut, corner=False):
    S = 4; n = size*S
    grad = np.linspace(0,1,n)[:,None,None]
    fill = Image.fromarray((np.array(top)*(1-grad) + np.array(bottom)*grad).repeat(n,1).astype(np.uint8))
    def poly(d): c = max(cut*S-d//2, 0); e = n-1-d; return [(d+c,d),(e-c,d),(e,d+c),(e,e-c),(e-c,e),(d+c,e),(d,e-c),(d,d+c)]
    al = Image.new("L", (n,n), 0); ImageDraw.Draw(al).polygon(poly(0), fill=255)
    g = ImageDraw.Draw(fill)
    for d, col, wd in [(0,DARK,6),(5,GOLD,9),(22,DARK,4)]:
        p = poly(d); g.line(p+p[:2], fill=col, width=wd, joint="curve")
    if corner:
        for cx in (13*S, n-13*S):
            for cy in (13*S, n-13*S): g.polygon([(cx-20,cy),(cx,cy-20),(cx+20,cy),(cx,cy+20)], fill=GOLD)
    fill.putalpha(al); fill.resize((size,size), Image.LANCZOS).save("art/ui/%s.png" % name)
frame("btn_normal", 128, (62,40,24), (32,20,13), 7)
frame("btn_hover", 128, (92,56,28), (50,30,17), 7)
frame("btn_pressed", 128, (168,30,26), (104,14,16), 7)
frame("btn_disabled", 128, (52,46,42), (34,30,28), 7)
frame("panel", 128, (44,28,19), (26,17,12), 9, True)
frame("inset", 128, (24,16,11), (36,24,16), 5)
