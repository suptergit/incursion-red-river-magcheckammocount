"""Generate an original scalar gradient for the immersive fill material."""
from math import floor
from pathlib import Path
from PIL import Image

# Cross-sections in the 256px material UV space. The last two sections
# approach the angle of the lower edge so the fill meets it evenly.
sections = [
    (34, 34, 96), (75, 75, 97), (111, 110, 97),
    (145, 137, 103), (175, 161, 111), (201, 181, 120),
    (220, 196, 132), (233, 208, 144),
]
pixels = []
size = 512
for row in range(size):
    y = (row+0.5)*256/size
    for col in range(size):
        x = (col+0.5)*256/size
        contour = []
        for left, right, center in sections:
            across = max(0, min(1, (x-center)/80 + 0.5))
            contour.append(left+(right-left)*across)
        index = 0
        while index < len(sections)-2 and y > contour[index+1]:
            index += 1
        segment = (y-contour[index])/(contour[index+1]-contour[index])
        extent = (index+max(0,min(1,segment)))/(len(sections)-1)
        linear = 1-extent
        srgb = 12.92*linear if linear <= 0.0031308 else 1.055*linear**(1/2.4)-0.055
        channel = floor(255*srgb+0.5)
        pixels.append((channel,channel,channel))
texture = Image.new("RGB",(size,size))
texture.putdata(pixels)
texture.save(Path(__file__).resolve().parents[1]/"Test_C/Binaries/Win64/ue4ss/Mods/MagCheckAmmoCount/Scripts/immersive-fill-order.png")
