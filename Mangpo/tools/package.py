"""Archive the authored Godot project, evidence and relative links only."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED
import re, posixpath

root=Path(__file__).resolve().parents[1]
out=root/'build'/'Mangpo-Project.zip'
out.parent.mkdir(exist_ok=True)
paths=[p for p in root.iterdir() if p.is_file() and p.suffix not in {'.tmp','.log'}]
for folder in ['city','core','entrance','fixtures','hall','psd','road','runner','sfx','train','station','surfaces','tools']:
    paths.extend(p for p in (root/folder).iterdir() if p.is_file() and p.suffix not in {'.tmp','.log'})
paths.extend([root/'research'/'.gdignore', root/'qa'/'.gdignore'])
paths.extend((root/'qa').glob('timing*.csv'))
paths.extend([root/'qa'/'lighting.csv',root/'qa'/'lighting.html'])
for folder in ['r0','r1','r2','r3','long','b1','move1','move2','move3','move4','casual_release',*[f'all{i}' for i in range(7)],*[f'light{i}' for i in range(1,6)]]:
    paths.extend(p for p in (root/'qa'/folder).iterdir() if p.suffix in {'.png','.zip'})
paths.append(root/'build'/'Mangpo-Walk.mp4')
paths.append(root/'build'/'Mangpo-Run.mp4')
paths.append(root/'build'/'Mangpo-Run.exe')
paths.extend([root/'build'/'Mangpo-Station.exe', root/'build'/'Mangpo-Station.mp4',root/'qa'/'exits.html'])
paths.extend([root/'build'/'Mangpo-Motion.exe', root/'build'/'Mangpo-Motion.mp4'])
for folder in [*sorted((root/'qa').glob('pose[0-9]*')),root/'qa'/'ui1',root/'qa'/'ui2',*[root/'qa'/n for n in ['drive1','drive2','map1','map2','map3','rail1','rail2','rail3','rail4','release5','speed5']]]:
    if folder.is_dir():
        paths.extend(p for p in folder.iterdir() if p.suffix in {'.csv','.png','.jpg','.zip'})
paths.extend(root/'qa'/n for n in ['ui1.log','ui2.log','speed5.log','travel_exe.log','motion_checks.log'])
paths.extend(root/'qa'/(n+'.log') for n in ['map1','map2','map3','rail1','rail2','rail3','rail4','release5'])
paths.extend([root/'build'/'.gdignore',root/'build'/'Mangpo.exe'])
with ZipFile(out,'w',compresslevel=3) as z:
    for path in sorted(set(paths)):
        key=path.relative_to(root).as_posix()
        assert not set(path.parts).intersection({'.venv','.godot','__pycache__'})
        assert not key.startswith('research/') or key=='research/.gdignore'
        mode=ZIP_STORED if path.suffix in {'.png','.jpg','.mp4','.zip'} else ZIP_DEFLATED
        if key.endswith('.log'):
            content=path.read_text(encoding='utf-8-sig').replace(str(root),'.').replace(root.as_posix(),'.')
            z.writestr('Mangpo/'+key,content,compress_type=mode)
        elif key=='QA_REPORT.md':
            # Keep evidence labels, not broken local links or personal frames, in the portable copy.
            report=path.read_text(encoding='utf-8')
            url='https://www.suwon.re.kr/data/file/research_reports/3535263116_3g4rIhkW_419390ac30e3aeb9fa3773b5cc2d52a31ead0bd7.pdf#page='
            report=re.sub(r'\(research/report(\d+)\.png\)',lambda m:'('+url+m.group(1)+')',report)
            report=re.sub(r'!?\[([^\]]*)\]\(research/v\d+\.jpg\)',r'\1',report)
            report=report.replace('(research/coords.py)','(tools/station_map.py)').replace('(research/mangpo.osm)','(https://www.openstreetmap.org/#map=17/37.24585/127.05755)')
            lines=report.splitlines()
            lines.insert(1,'\n> 배포본에서 V 번호는 개인 촬영본의 초 단위 관찰 지점이다. 원본과 해당 프레임은 제외했다. [자료 출처 및 시점](REFERENCES.md)을 참고한다.\n')
            z.writestr('Mangpo/'+key,'\n'.join(lines),compress_type=mode)
        else:
            z.write(path,'Mangpo/'+key,compress_type=mode)
with ZipFile(out) as z:
    assert z.testzip() is None
    print('OK',out.name,len(z.namelist()),out.stat().st_size,'bytes')
    for path in ['project.godot','main.tscn','build/Mangpo.exe','build/Mangpo-Station.exe','build/Mangpo-Station.mp4','qa/exits.html','train/cab.glb','psd/opened.glb','build/Mangpo-Motion.exe','build/Mangpo-Motion.mp4','build/Mangpo-Run.exe','build/Mangpo-Run.mp4','runner/kit.glb','qa/move2/source.zip','qa/move4/source.zip','build/Mangpo-Walk.mp4','PROGRESS.md','qa/all6/source.zip','qa/light5/source.zip','qa/lighting.html','qa/lighting.csv']:
        assert 'Mangpo/'+path in z.namelist()
    for p in z.namelist():
        if p.endswith('.md'):
            for key in re.findall(r'\]\(([^)]+)\)', z.read(p).decode('utf-8')):
                if key.startswith(('http://','https://','#')): continue
                check=posixpath.normpath((Path(p).parent/key).as_posix())
                if check not in z.namelist() and not any(a.startswith(check+'/') for a in z.namelist()):
                    raise ValueError(('broken relative link',p,key))
