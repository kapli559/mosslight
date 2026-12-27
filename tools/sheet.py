import sys
from PIL import Image
names=sys.argv[2:]; W=960; ims=[Image.open(f's/{n}.png').convert('RGB').resize((W,540)) for n in names]
c=2; r=(len(ims)+1)//2; o=Image.new('RGB',(W*c,540*r))
for i,m in enumerate(ims): o.paste(m,((i%c)*W,(i//c)*540))
o.save(sys.argv[1],quality=88)
