# can trees be climbed? 4 parallel parts without a window; "pic" shows one part in a window: logs/c.jpg
cd "$(dirname "$0")"; E=$(bash chk.sh); [ -n "$E" ] && { echo "$E"; exit 1; }; cd game; G=../engine/Godot_v4.8-stable_win64_console.exe; rm -f ../logs/s/climb_*.png
if [ "$1" = pic ]; then timeout 60 $G --path . -- testclimb 2>&1 | grep -E "^ +tree|CLIMB|SCRIPT"
cd ../logs; python -c "
from PIL import Image; import glob
f=sorted(glob.glob('s/climb_*.png'),key=lambda x:int(x.split('_')[1][:-4]))[:12]; o=Image.new('RGB',(2560,360*max(1,-(-len(f)//4))))
for i,x in enumerate(f): o.paste(Image.open(x).convert('RGB'),((i%4)*640,(i//4)*360))
o.save('c.jpg',quality=86)"
else for r in 0 1 2 3; do timeout 70 $G --headless --fixed-fps 60 --path . -- testclimb@$r > ../logs/cl_$r.log 2>&1 & done; wait; cat ../logs/cl_*.log | grep -E "^ +tree|CLIMB|SCRIPT"; fi
