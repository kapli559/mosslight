# puts the pictures logs/s/<name>0..n.png on one sheet: python sheet.py <name> <count>
import sys
from PIL import Image
k, n = sys.argv[1], int(sys.argv[2]); o = Image.new("RGB", (1920, 540 * ((n + 1) // 2)))
for i in range(n): o.paste(Image.open(f"logs/s/{k}{i}.png").convert("RGB").resize((960, 540), 3), (i % 2 * 960, i // 2 * 540))
o.save(f"logs/{k}.jpg", quality=86)
