import sys, io, cairosvg
from PIL import Image
from core import D, export
def sheet(ds, path, n=8, s=190):
    im = Image.new('RGB', (n * s, -(-len(ds) // n) * s), 'white')
    for i, d in enumerate(ds):
        svg = export(d)[0]
        t = Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(), output_width=s - 8, output_height=s - 8)))
        im.paste(t, ((i % n) * s + 4, (i // n) * s + 4), t)
    im.save(path)
if __name__ == '__main__':
    for m in sys.argv[2:]: __import__(m).build()
    print(len(D.all)); sheet(D.all, sys.argv[1])
