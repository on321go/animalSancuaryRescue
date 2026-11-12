import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Ellipse, Rectangle
import numpy as np
def smooth(pts, n=3):
    p=np.array(pts,float)
    for _ in range(n):
        q=[]
        for i in range(len(p)):
            a=p[i]; b=p[(i+1)%len(p)]
            q.append(0.75*a+0.25*b); q.append(0.25*a+0.75*b)
        p=np.array(q)
    return p
def line(pts,n=3):
    p=np.array(pts,float)
    for _ in range(n):
        q=[p[0]]
        for i in range(len(p)-1):
            a=p[i]; b=p[i+1]
            q.append(0.75*a+0.25*b); q.append(0.25*a+0.75*b)
        q.append(p[-1]); p=np.array(q)
    return p
fig,ax=plt.subplots(figsize=(16,10),dpi=130)
ax.set_facecolor("#7cc4e8")
coast=[(10,62),(28,24),(66,8),(108,12),(126,34),(131,58),(150,70),(176,62),(206,56),(236,64),(262,54),(292,48),(318,54),(336,68),(338,80),(322,86),(302,82),(298,102),(282,120),(254,126),(232,110),(214,118),(192,130),(162,126),(142,112),(130,128),(112,146),(72,152),(38,142),(16,114),(6,86)]
c=smooth(coast)
ax.add_patch(Polygon(smooth([(x+(x-170)*0.035, y+(y-80)*0.06) for x,y in coast]),closed=True,fc="#f1e3b0",ec="none"))
ax.add_patch(Polygon(c,closed=True,fc="#9ad37a",ec="#e8d9a0",lw=5))
ax.add_patch(Polygon(smooth([(22,40),(40,22),(70,13),(104,17),(118,36),(122,62),(110,76),(60,78),(18,74)]),closed=True,fc="#6fb45c",ec="none",alpha=.9))
ax.add_patch(Polygon(smooth([(14,86),(60,84),(112,84),(124,100),(120,124),(104,142),(72,146),(40,138),(18,112)]),closed=True,fc="#a8d9a0",ec="none",alpha=.95))
ax.add_patch(Polygon(smooth([(150,76),(178,68),(206,62),(222,70),(218,92),(150,92)]),closed=True,fc="#7dbb66",ec="none",alpha=.95))
ax.add_patch(Polygon(smooth([(236,72),(262,62),(292,56),(312,62),(300,80),(292,104),(276,116),(256,120),(238,106)]),closed=True,fc="#dbe6c4",ec="none",alpha=.95))
r=line([(121,16),(127,40),(122,62),(134,84),(138,104),(131,128)])
ax.plot(r[:,0],r[:,1],color="#5fb0e0",lw=11,solid_capstyle="round")
r2=line([(52,20),(60,40),(84,52),(108,58),(123,62)])
ax.plot(r2[:,0],r2[:,1],color="#5fb0e0",lw=5,solid_capstyle="round")
ax.add_patch(Ellipse((62,118),58,32,fc="#5fb0e0",ec="#f1e3b0",lw=4))
ax.add_patch(Ellipse((98,100),14,9,fc="#5fb0e0",ec="none"))
ax.add_patch(Ellipse((34,98),12,8,fc="#5fb0e0",ec="none"))
ax.add_patch(Ellipse((226,116),22,14,fc="#7cc4e8",ec="none"))
main=line([(300,88),(262,92),(226,98),(186,104),(150,100),(136,96),(112,82),(80,80),(44,82)])
ax.plot(main[:,0],main[:,1],color="#e3d3a6",lw=7,solid_capstyle="round")
for pts in ([(80,80),(74,58),(86,36),(70,22)],[(80,80),(96,92),(104,112),(96,130)],[(186,104),(184,84),(196,70)],[(186,104),(190,122)],[(262,92),(268,72),(290,62),(322,72)],[(262,92),(256,114)]):
    p=line(pts); ax.plot(p[:,0],p[:,1],color="#e3d3a6",lw=4,solid_capstyle="round")
for a,b in (((132,97),(140,97)),((119,61),(127,63))):
    ax.plot([a[0],b[0]],[a[1],b[1]],color="#b98556",lw=9,solid_capstyle="butt",zorder=5)
ax.add_patch(Rectangle((170,96),26,18,fc="#a6dc84",ec="#4f9a4a",lw=3,zorder=4))
ax.text(183,105,"Sanctuary",ha="center",va="center",fontsize=11,weight="bold",color="#3d5a2e",zorder=6)
for (x,y) in [(246,84),(256,76),(270,82),(280,74),(250,100),(266,102),(280,96),(290,84)]:
    ax.add_patch(Rectangle((x-3.5,y-3),7,6,fc="#f3d9a4",ec="#e8674f",lw=2,zorder=4))
ax.add_patch(Rectangle((323,60),5,14,fc="#fffaf0",ec="#e8674f",lw=2,zorder=6)); ax.text(331,57,"Lighthouse",fontsize=9,color="#333",ha="center",va="bottom")
ax.text(226,117,"Harbour",fontsize=9,color="#134",ha="center",va="center")
for (x,y) in [(40,40),(52,30),(64,58),(78,28),(92,40),(100,52),(44,60),(96,68),(30,56),(108,30)]:
    ax.add_patch(Ellipse((x,y),9,9,fc="#3f8a4a",ec="none",zorder=4))
for (x,y) in [(160,80),(170,74),(182,78),(194,72),(206,74),(212,84),(164,88)]:
    ax.add_patch(Ellipse((x,y),7,7,fc="#4a9a55",ec="none",zorder=4))
for (x,y) in [(176,84),(200,82)]:
    ax.add_patch(Ellipse((x,y),5,3.2,fc="#b9895a",ec="none",zorder=4))
def tag(x,y,title,sub):
    ax.text(x,y,title,ha="center",va="center",fontsize=15,weight="bold",color="#2f3a2a",zorder=8,bbox=dict(boxstyle="round,pad=0.35",fc="#fffaf0",ec="none",alpha=.92))
    ax.text(x,y+8.5,sub,ha="center",va="center",fontsize=9.5,color="#3a3a3a",zorder=8,bbox=dict(boxstyle="round,pad=0.2",fc="#fffaf0",ec="none",alpha=.8))
tag(68,44,"1  River and Woods","deep woods, a river down from the hills")
tag(62,114,"2  Duck Marsh and Lagoon","a lagoon behind a sandbar, reeds, ponds")
tag(176,142,"3  Sanctuary and Regrowing Woods","home in the middle; north of it, woods to cut that grow back")
tag(282,30,"4  Town","more homes, a harbour, the lighthouse out on its spit")
def isle(pts,fc,name,sub,lx,ly):
    ax.add_patch(Polygon(smooth(pts),closed=True,fc=fc,ec="#ffffff",lw=2,ls="--",alpha=.95))
    ax.text(lx,ly,name,ha="center",va="center",fontsize=13,weight="bold",color="#333")
    ax.text(lx,ly+7,sub,ha="center",va="center",fontsize=9,color="#444")
isle([(20,-52),(60,-64),(104,-56),(120,-36),(96,-20),(50,-16),(18,-30)],"#e9eef5","Cold Mountains","its own map, loaded when you cross",68,-42)
isle([(214,166),(262,158),(312,166),(326,188),(296,206),(240,208),(206,190)],"#f3dfa2","Desert Oasis","its own map, loaded when you cross",266,182)
isle([(-70,70),(-40,56),(-22,76),(-28,104),(-58,112),(-78,94)],"#d9d2ea","?","more later",-50,84)
ax.plot([62,62],[8,-18],color="#b98556",lw=7,ls=(0,(1,1.2)),zorder=5); ax.text(67,-4,"bridge to unlock",fontsize=9,color="#222")
ax.plot([258,258],[127,160],color="#b98556",lw=7,ls=(0,(1,1.2)),zorder=5); ax.text(263,146,"bridge to unlock",fontsize=9,color="#222")
ax.plot([6,-24],[86,86],color="#b98556",lw=7,ls=(0,(1,1.2)),zorder=5)
ax.add_patch(Rectangle((-78,150),104,66,fc="none",ec="#1d3b53",lw=2))
ax.text(-26,183,"Today's whole map\nis this big\n(104 by 66 spots)",ha="center",va="center",fontsize=11,color="#1d3b53")
ax.text(130,-76,"Home island: a rough layout to mark up",fontsize=20,weight="bold",ha="center",color="#16324a")
ax.text(130,-66,"One continuous island, about 330 by 150 spots. Shapes, names and places are all up for change.",fontsize=11,ha="center",color="#16324a")
ax.set_xlim(-90,350); ax.set_ylim(222,-84); ax.set_aspect("equal"); ax.axis("off")
plt.tight_layout(pad=0.3)
plt.savefig("home-island-layout.png",facecolor="#7cc4e8")
