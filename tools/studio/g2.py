import sys
from PIL import Image
a=[Image.open(f's_{n}.png').resize((1100,619)) for n in sys.argv[1:]]
o=Image.new('RGB',(1100,619*len(a)))
for i,x in enumerate(a): o.paste(x,(0,619*i))
o.save('g.png')
