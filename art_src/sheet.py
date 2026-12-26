import sys,glob; from PIL import Image
fs=sorted(sum((glob.glob(p) for p in sys.argv[2:]),[])); n=len(fs); c=min(n,8); s=240
im=Image.new("RGB",(c*s,((n+c-1)//c)*s),(14,40,48))
for i,f in enumerate(fs):
    a=Image.open(f).convert("RGBA"); a.thumbnail((s,s)); im.paste(a,(i%c*s,i//c*s),a)
im.save(sys.argv[1])
