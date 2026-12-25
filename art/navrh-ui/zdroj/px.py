import zipfile,io
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
Q=1.2; E=12192000/1920
scr=['hud','build','voda','pets','battle']
z=zipfile.ZipFile('ui.pptx','w',zipfile.ZIP_DEFLATED)
NS='xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"'
H='<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
R='http://schemas.openxmlformats.org/officeDocument/2006/relationships'
def rel(l): return H+'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'+''.join(f'<Relationship Id="{i}" Type="{R}/{t}" Target="{g}"/>' for i,t,g in l)+'</Relationships>'
TREE='<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr/>'
m=0
for n,s in enumerate(scr,1):
    pics='';rels=[('rId1','slideLayout','../slideLayouts/slideLayout1.xml')];poc=0
    for k in range(3):
        sh=Image.open(f's_{s}_{k}.png').convert('RGBA')
        for j in range(8):
            im=sh.crop((0,j*1080,1920,(j+1)*1080)); bb=im.getchannel('A').getbbox()
            if not bb: continue
            m+=1;poc+=1;im=im.crop(bb);f=io.BytesIO();plna=im.getchannel('A').getextrema()[0]==255 and im.size==(1920,1080)
            ext='jpg' if plna else 'png'
            im.convert('RGB').save(f,'JPEG',quality=90) if plna else im.save(f,'PNG',optimize=True)
            z.writestr(f'ppt/media/i{m}.{ext}',f.getvalue()); rels.append((f'rId{poc+1}','image',f'../media/i{m}.{ext}'))
            x,y,w,h=[int(v*E) for v in (bb[0],bb[1],im.width,im.height)]
            pics+=f'<p:pic><p:nvPicPr><p:cNvPr id="{poc+1}" name="{s}{poc}"/><p:cNvPicPr/><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed="rId{poc+1}"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr><a:xfrm><a:off x="{x}" y="{y}"/><a:ext cx="{w}" cy="{h}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>'
    print(s,poc)
    z.writestr(f'ppt/slides/slide{n}.xml',f'{H}<p:sld {NS}><p:cSld><p:spTree>{TREE}{pics}</p:spTree></p:cSld></p:sld>'); z.writestr(f'ppt/slides/_rels/slide{n}.xml.rels',rel(rels))
N=len(scr)
z.writestr('ppt/slideLayouts/slideLayout1.xml',f'{H}<p:sldLayout {NS} type="blank"><p:cSld><p:spTree>{TREE}</p:spTree></p:cSld></p:sldLayout>')
z.writestr('ppt/slideLayouts/_rels/slideLayout1.xml.rels',rel([('rId1','slideMaster','../slideMasters/slideMaster1.xml')]))
z.writestr('ppt/slideMasters/slideMaster1.xml',f'{H}<p:sldMaster {NS}><p:cSld><p:spTree>{TREE}</p:spTree></p:cSld><p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/><p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst></p:sldMaster>')
z.writestr('ppt/slideMasters/_rels/slideMaster1.xml.rels',rel([('rId1','slideLayout','../slideLayouts/slideLayout1.xml'),('rId2','theme','../theme/theme1.xml')]))
c=''.join(f'<a:{k}><a:srgbClr val="{v}"/></a:{k}>' for k,v in dict(dk1='000000',lt1='FFFFFF',dk2='2A0A0C',lt2='EEEEEE',accent1='E2571F',accent2='2596E8',accent3='4FA634',accent4='8CC4F0',accent5='FFB71F',accent6='7C52D6',hlink='2596E8',folHlink='7C52D6').items())
fn='<a:latin typeface="Arial"/><a:ea typeface=""/><a:cs typeface=""/>';sf='<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
z.writestr('ppt/theme/theme1.xml',f'{H}<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="T"><a:themeElements><a:clrScheme name="T">{c}</a:clrScheme><a:fontScheme name="T"><a:majorFont>{fn}</a:majorFont><a:minorFont>{fn}</a:minorFont></a:fontScheme><a:fmtScheme name="T"><a:fillStyleLst>{sf*3}</a:fillStyleLst><a:lnStyleLst>{("<a:ln w=%s6350%s>"%(chr(34),chr(34))+sf+"</a:ln>")*3}</a:lnStyleLst><a:effectStyleLst>{"<a:effectStyle><a:effectLst/></a:effectStyle>"*3}</a:effectStyleLst><a:bgFillStyleLst>{sf*3}</a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>')
z.writestr('ppt/presentation.xml',f'{H}<p:presentation {NS}><p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId100"/></p:sldMasterIdLst><p:sldIdLst>'+''.join(f'<p:sldId id="{255+i}" r:id="rId{i}"/>' for i in range(1,N+1))+'</p:sldIdLst><p:sldSz cx="12192000" cy="6858000"/><p:notesSz cx="6858000" cy="9144000"/></p:presentation>')
z.writestr('ppt/_rels/presentation.xml.rels',rel([('rId100','slideMaster','slideMasters/slideMaster1.xml')]+[(f'rId{i}','slide',f'slides/slide{i}.xml') for i in range(1,N+1)]))
z.writestr('_rels/.rels',rel([('rId1','officeDocument','ppt/presentation.xml')]))
P='application/vnd.openxmlformats-officedocument.presentationml.'
z.writestr('[Content_Types].xml',H+'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Default Extension="jpg" ContentType="image/jpeg"/>'+f'<Override PartName="/ppt/presentation.xml" ContentType="{P}presentation.main+xml"/><Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="{P}slideMaster+xml"/><Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="{P}slideLayout+xml"/><Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>'+''.join(f'<Override PartName="/ppt/slides/slide{i}.xml" ContentType="{P}slide+xml"/>' for i in range(1,N+1))+'</Types>')
z.close()
W=Image.new('RGB',(1920,1080))
for i,s in enumerate(['hud','build','pets','battle']): W.paste(Image.open(f'n_{s}.png').convert('RGB').resize((960,540)),(i%2*960,i//2*540))
W.save('ctyri.png')
