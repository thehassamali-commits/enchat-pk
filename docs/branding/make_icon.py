from PIL import Image, ImageDraw, ImageFilter
import os, sys
S = 4096          # working canvas
K = S / 1024.0    # design units are 0..1024

def p(*v): return [x * K for x in v]

def bubble_mask(color_fill=(255,255,255,255), keyhole=None):
    """Return RGBA layer with the white bubble (keyhole punched out)."""
    im = Image.new("RGBA", (S, S), (0,0,0,0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle(p(232,246,792,666), radius=130*K, fill=color_fill)
    d.polygon(p(330,600, 296,806, 520,640), fill=color_fill)
    return im

def keyhole_layer():
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    d.ellipse(p(512-64,438-64,512+64,438+64), fill=255)
    d.polygon(p(484,470, 540,470, 572,590, 452,590), fill=255)
    d.rounded_rectangle(p(452,566,572,598), radius=14*K, fill=255)
    return m

def foreground(mono=False):
    """Transparent PNG with the bubble; keyhole is transparent (shows bg)."""
    base = bubble_mask()
    hole = keyhole_layer()
    a = base.split()[3]
    a = Image.composite(Image.new("L",(S,S),0), a, hole)
    out = Image.new("RGBA", (S,S), (255,255,255,0))
    col = (0,0,0,255) if mono else (255,255,255,255)
    solid = Image.new("RGBA", (S,S), col)
    out = Image.composite(solid, out, a)
    # make the art smaller and centre it (art spans y 246..806, centre 526)
    f = 0.74
    n = int(S * f)
    small = out.resize((n, n), Image.LANCZOS)
    canvas = Image.new("RGBA", (S, S), (255,255,255,0))
    cx = S // 2
    cy = int(S * 0.5)
    # shift so that the art centre (526/1024 of the canvas) lands on the middle
    art_cy = 526.0 / 1024.0 * n
    canvas.paste(small, (cx - n // 2, int(cy - art_cy)), small)
    return canvas

def background():
    # diagonal gradient 3B82F6 -> 1E40AF
    g = Image.new("RGB", (256,256))
    px = g.load()
    c1=(0x3B,0x82,0xF6); c2=(0x1E,0x3A,0xAE)
    for y in range(256):
        for x in range(256):
            t=(x+y)/510.0
            px[x,y]=tuple(int(c1[i]+(c2[i]-c1[i])*t) for i in range(3))
    return g.resize((S,S), Image.BICUBIC).convert("RGBA")

def shadow(fg):
    a = fg.split()[3].filter(ImageFilter.GaussianBlur(28*K/4))
    sh = Image.new("RGBA",(S,S),(10,25,90,0))
    sh.putalpha(a.point(lambda v:int(v*0.32)))
    off = Image.new("RGBA",(S,S),(0,0,0,0))
    off.paste(sh,(0,int(14*K)))
    return off

def full_icon(round_mask=True, radius=230):
    bg = background()
    fg = foreground()
    comp = Image.alpha_composite(bg, shadow(fg))
    comp = Image.alpha_composite(comp, fg)
    if round_mask:
        m = Image.new("L",(S,S),0)
        ImageDraw.Draw(m).rounded_rectangle([0,0,S-1,S-1], radius=radius*K, fill=255)
        comp.putalpha(m)
    return comp

def save(im, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.resize((size,size), Image.LANCZOS).save(path, optimize=True)

out = sys.argv[1]
res = os.path.join(out, "res")
# legacy launcher icons (square with rounded corners, like Android 7)
legacy = full_icon(True, 230)
for d, s in {"mdpi":48,"hdpi":72,"xhdpi":96,"xxhdpi":144,"xxxhdpi":192}.items():
    save(legacy, f"{res}/mipmap-{d}/ic_launcher.png", s)
# round legacy
rnd = full_icon(False)
m = Image.new("L",(S,S),0); ImageDraw.Draw(m).ellipse([0,0,S-1,S-1], fill=255); rnd.putalpha(m)
for d, s in {"mdpi":48,"hdpi":72,"xhdpi":96,"xxhdpi":144,"xxxhdpi":192}.items():
    save(rnd, f"{res}/mipmap-{d}/ic_launcher_round.png", s)
# adaptive foreground/mono: 108dp canvas; our art lives in the central 66%
fgl = foreground(False)
mono = foreground(True)
# the art spans ~ 232..792 of 1024 = within safe zone (172..852)
for d, s in {"mdpi":108,"hdpi":162,"xhdpi":216,"xxhdpi":324,"xxxhdpi":432}.items():
    save(fgl, f"{res}/mipmap-{d}/ic_launcher_foreground.png", s)
    save(mono, f"{res}/mipmap-{d}/ic_launcher_monochrome.png", s)
# store / preview art
save(full_icon(False), f"{out}/enchat_icon_512.png", 512)
save(full_icon(True, 230), f"{out}/enchat_icon_512_rounded.png", 512)
save(full_icon(True,230), f"{out}/enchat_icon_1024.png", 1024)
print("ok")
