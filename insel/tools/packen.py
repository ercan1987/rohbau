# Packt /tmp/insel_roh.bin (aus backen.gd oder welt_machen.gd) stark komprimiert nach assets/welt/insel.bin
import struct,os,zstandard as z
r=open('/tmp/insel_roh.bin','rb').read(); n=256*256*64*2; c=z.ZstdCompressor(level=22); a=c.compress(r[:n]); b=c.compress(r[n:])
p=os.path.dirname(os.path.abspath(__file__))+'/../assets/welt/insel.bin'; open(p,'wb').write(struct.pack('<II',len(a),len(r)-n)+a+b); print('Insel',len(a),'Netze',len(b))
