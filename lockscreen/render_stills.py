# Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
# Weekscape lock screen stills: the waves and floating digits in each colour, at common screen sizes.
import resvg_py, io, sys, json, random, pathlib
from PIL import Image
OUT=pathlib.Path(sys.argv[1]); OUT.mkdir(parents=True,exist_ok=True)
P={'0':"M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 L 80 112 C 80 128.569 66.569 142 50 142 C 33.431 142 20 128.569 20 112 Z",'1':"M 20 36.8 L 48 20 L 48 142",'2':"M 20 50 C 20 33.431 33.431 20 50 20 C 66.569 20 80 33.431 80 50 C 80 87.1 20 95.64 20 142 L 80 142",'3':"M 20 44.4 C 22.902 28.94 37.331 18.366 53.008 20.211 C 68.684 22.055 80.244 35.688 79.451 51.396 C 78.658 67.104 65.783 79.512 50 79.78 C 65.63 80.163 78.356 92.928 79.244 109.114 C 80.132 125.301 68.884 139.481 53.397 141.699 C 37.91 143.917 23.376 133.43 20 117.6",'4':"M 33.6 20 L 20 95.64 L 80 95.64 M 72 56.6 L 72 142",'5':"M 80 20 L 20 20 L 20 72.46 C 60 66.767 80 78.967 80 109.06 C 80 127.252 66.569 142 50 142 C 32.667 142 22.667 139.153 20 133.46",'6':"M 76 20 C 38.667 36.267 20 66.933 20 112 C 20 128.569 33.431 142 50 142 C 66.569 142 80 128.569 80 112 L 80 109.78 C 80 93.211 66.569 79.78 50 79.78 C 33.431 79.78 20 93.211 20 109.78",'7':"M 20 20 L 80 20 C 60 56.6 48.667 97.267 46 142",'8':"M 50 20 C 66.569 20 80 33.382 80 49.89 C 80 66.398 66.569 79.78 50 79.78 C 33.431 79.78 20 66.398 20 49.89 C 20 33.382 33.431 20 50 20 M 50 79.78 C 66.569 79.78 80 93.708 80 110.89 C 80 128.072 66.569 142 50 142 C 33.431 142 20 128.072 20 110.89 C 20 93.708 33.431 79.78 50 79.78",'9':"M 24 142 C 61.333 125.733 80 95.067 80 50 C 80 33.431 66.569 20 50 20 C 33.431 20 20 33.431 20 50 L 20 49.78 C 20 66.349 33.431 79.78 50 79.78 C 66.569 79.78 80 66.349 80 49.78"}
PAL={"grey":["#e2e2e6","#9c9ca4","#c4c4ca","#7d7d86"],"candy":["#ff8fb1","#ffb36b","#ffe066","#c79bff"],"ocean":["#5ec8ff","#3f7cff","#47e0c4","#8fb4ff"],"sunset":["#ff6a52","#ff9e45","#ffcf5a","#ff5fa2"]}
SIZES={"mac-2560x1600":(2560,1600),"mac-2880x1864":(2880,1864),"mac-3024x1964":(3024,1964),"mac-3456x2234":(3456,2234),
"windows-1920x1080":(1920,1080),"windows-2560x1440":(2560,1440),"windows-3840x2160":(3840,2160),
"iphone-1170x2532":(1170,2532),"iphone-1179x2556":(1179,2556),"iphone-1290x2796":(1290,2796),
"ipad-1640x2360":(1640,2360),"ipad-2048x2732":(2048,2732)}
def waves(W,H):
    s=max(W/1600,H/1000);ox=(W-1600*s)/2;oy=(H-1000*s)/2
    return f'<rect width="{W}" height="{H}" fill="#050506"/><g transform="translate({ox} {oy}) scale({s})" fill="url(#wa)"><path d="M-60 210C420 40 820 420 1700 60V1100H-60z"/><path d="M-60 430C460 230 900 640 1700 240V1100H-60z"/><path d="M-60 650C500 440 980 860 1700 450V1100H-60z"/><path d="M-60 860C540 660 1040 1060 1700 680V1100H-60z"/></g>'
def scene(W,H,pal,digits="2027"):
    port=H>W; u=min(W,H)
    h=u*(0.42 if port else 0.40); sc=h/162; w=100*sc
    n=len(digits); tilt=[-5,4,-3,6]; lift=[-0.03,0.025,-0.02,0.03]
    if port:   # two rows low on the screen, under the phone's own clock
        rows=[digits[:2],digits[2:]]; ys=[H*0.50,H*0.50+h*0.88]
    else:      # one row along the bottom, running off both edges a little
        rows=[digits]; ys=[H-h-H*0.11]
    g=""; k=0
    for r,row in enumerate(rows):
        tot=sum(w*(0.68 if c=="1" else 1) for c in row)-w*0.14*(len(row)-1)
        x=(W-tot)/2+(w*0.18 if (port and r==1) else 0)
        for c in row:
            cw=w*(0.68 if c=="1" else 1)
            cx=x+cw/2; cy=ys[r]+h/2+lift[k%4]*h
            g+=f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({tilt[k%4]}) translate({-cw/2:.1f} {-h/2:.1f}) scale({sc:.4f})"><path d="{P[c]}" stroke="{pal[k%4]}" stroke-opacity=".8" stroke-width="40"/></g>'
            x+=cw-w*0.14; k+=1
    glow=f'<radialGradient id="gl" cx=".5" cy="1" r=".8"><stop stop-color="{pal[1]}" stop-opacity=".16"/><stop offset="1" stop-color="{pal[1]}" stop-opacity="0"/></radialGradient>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><defs><linearGradient id="wa" x1="0" y1="0" x2=".5" y2="1"><stop stop-color="#1d2027"/><stop offset=".55" stop-color="#0a0a0c"/></linearGradient>{glow}</defs>{waves(W,H)}<rect width="{W}" height="{H}" fill="url(#gl)"/><g fill="none" stroke-linecap="round" stroke-linejoin="round">{g}</g></svg>'
only=sys.argv[2:] 
for name,(W,H) in SIZES.items():
    for col,pal in PAL.items():
        if only and f"{name}-{col}" not in only: continue
        png=bytes(resvg_py.svg_to_bytes(svg_string=scene(W,H,pal)))
        ex=Image.Exif(); ex[315]="Arham Shah"; ex[33432]="© 2026 Arham Shah. Weekscape, designed and made by Arham Shah."
        Image.open(io.BytesIO(png)).convert("RGB").save(OUT/f"weekscape-lockscreen-{col}-{name}.jpg",quality=92,optimize=True,exif=ex)
print("done")
