import sys, numpy as np
from PIL import Image, ImageDraw
from collections import Counter
from scipy import ndimage
src=dict(zip(["duckling","kitten","bunny","owl","raccoon","hedgehog","fox"],["5887a80b","172a97d0","93f79fff","79389740","96f82341","22d39b3e","e9fd6cd5"]))
H=dict(duckling=32,kitten=36,bunny=40,owl=36,raccoon=38,hedgehog=32,fox=40)
COL=20
out={}
for n,k in src.items():
    a=np.asarray(Image.open(f"/mnt/user-data/uploads/{k}-image.png").convert("RGB")).astype(int)
    bg=np.median(a[:40,:40].reshape(-1,3),axis=0)
    near=np.abs(a-bg).sum(2)<34
    lab,_=ndimage.label(near)
    border=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
    back=np.isin(lab,list(border))
    fg=~back
    # keep the biggest foreground blob only
    l2,c=ndimage.label(fg); sizes=ndimage.sum(fg,l2,range(1,c+1)); fg=l2==(1+int(np.argmax(sizes)))
    ys,xs=np.where(fg); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    h=H[n]; cell=(y1-y0)/h; w=int(round((x1-x0)/cell))
    rgb=np.zeros((h,w,3),np.uint8); al=np.zeros((h,w),np.uint8)
    for j in range(h):
        for i in range(w):
            ya,yb=int(y0+j*cell),max(int(y0+(j+1)*cell),int(y0+j*cell)+1); xa,xb=int(x0+i*cell),max(int(x0+(i+1)*cell),int(x0+i*cell)+1)
            m=fg[ya:yb,xa:xb]
            if m.mean()<0.5: continue
            px=a[ya:yb,xa:xb][m]
            q=(px//12)
            key=Counter(map(tuple,q)).most_common(1)[0][0]
            sel=(q==key).all(1)
            rgb[j,i]=px[sel].mean(0); al[j,i]=255
    out[n]=(rgb,al)
# one shared palette
allpx=np.concatenate([r[a_>0] for r,a_ in out.values()])
pal_img=Image.fromarray(allpx.reshape(1,-1,3)).quantize(48,method=Image.Quantize.MEDIANCUT,kmeans=3)
for n,(rgb,al) in out.items():
    q=Image.fromarray(rgb).quantize(palette=pal_img,dither=Image.Dither.NONE).convert("RGB")
    im=Image.merge("RGBA",(*q.split(),Image.fromarray(al)))
    im.save(f"{n}.png"); print(n,im.size,len(set(im.convert('RGB').getdata())))
names=list(out)
sheet=Image.new("RGB",(7*330,400),(120,170,110))
for i,n in enumerate(names):
    im=Image.open(f"{n}.png"); big=im.resize((im.width*5,im.height*5),Image.NEAREST)
    sheet.paste(big,(i*330+10,20),big)
sheet.save("sheet.png")
# After this, kitten.png has its baked ground shadow removed by hand-rule:
# pixels within 30 of (181,141,140) in the bottom 8 rows are cleared, then cropped.
