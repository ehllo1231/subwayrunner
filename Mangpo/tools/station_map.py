"""Check/project the eight OSM entrance centres. Write the offline render index."""
from pathlib import Path
import math,re,json
import numpy as np
root=Path(__file__).resolve().parents[1]
# OSM contributors, ODbL. Positions observed on the eight entrance nodes.
nodes=[
 (2642116414,127.0587152,37.2455000),(2642115410,127.0569850,37.2454461),
 (2642115027,127.0563297,37.2454123),(2642114045,127.0562611,37.2459819),
 (2642109647,127.0568189,37.2462068),(2642112372,127.0571193,37.2462132),
 (2642112897,127.0576262,37.2460108),(2642118895,127.0591916,37.2460520)]
code=(root/'station/access.gd').read_text(encoding='utf8')
mouths=[]
for idx,s in enumerate(['N','E','S','S','W','W','N','N'],1):
    x,y,z=map(float,re.search(f'{idx}:Vector3[(]([^)]+)',code)[1].split(','))
    a,b=dict(N=(0,-12),E=(12,0),S=(0,12),W=(-12,0))[s]
    mouths.append([x+a,z+b])
g=np.array(mouths)
survey=np.array([[(lon-127.0568913)*88710,(lat-37.245608)*110989] for _,lon,lat in nodes])
a=survey-survey.mean(axis=0)
b=np.column_stack((-g[:,1],-g[:,0]))
b-=b.mean(axis=0)
u,_,v=np.linalg.svd(a.T@b)
assert np.linalg.det(u@v)>0
r=np.linalg.norm(a@u@v-b,axis=1)
print('Rigid alignment, entrance centre RMS (m)',round(np.sqrt(np.mean(r*r)),3),'max (m)',round(r.max(),3))
assert r.max()<1.6
info=[dict(id=i+1,osm=nodes[i][0],lat=nodes[i][2],lon=nodes[i][1],x=round(160+(118-z)*3.46,1),y=round(310+x*3.46,1)) for i,(x,z) in enumerate(mouths)]
template="""<!doctype html>
<html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>K241 망포역 출구 배치</title>
<style>
*{box-sizing:border-box}body{background:#edf1f2;color:#142338;font-family:"Malgun Gothic",sans-serif;margin:0}main{max-width:1170px;margin:0 auto;padding:26px}header,section,.bar{display:flex;align-items:center;justify-content:space-between;gap:20px}
h1{font-size:26px;letter-spacing:-.06em}b{color:#0e355c}header span{font-weight:bold;color:#233d52;font-size:15px}kbd{background:#ffcc44;color:#19252a;border-radius:6px;padding:4px 8px}svg{width:100%;display:block;background:#f8faf9;border-radius:17px;border:1px solid #dae2e8}
text{font-family:"Malgun Gothic",sans-serif;font-weight:bold;fill:#3c5866;font-size:23px;text-anchor:middle;dominant-baseline:middle}.mark{cursor:pointer;outline:none}.mark circle{fill:#ffce47;stroke:#996623;stroke-width:2}.mark text{fill:#152335;font-size:25px}.mark[aria-pressed="true"] circle,.mark:focus circle,.mark:hover circle{fill:#123b65;stroke:#fff;stroke-width:5}.mark[aria-pressed="true"] text,.mark:hover text,.mark:focus text{fill:white}section{align-items:stretch;margin-top:18px}section img{border-radius:15px;display:block;width:100%}section>a{width:58%}article{flex:1;background:white;padding:22px 28px;border-radius:15px}small,footer{font-size:13px;line-height:1.8;color:#556976}h2{letter-spacing:-.055em;font-size:26px}a{color:#125579;text-underline-offset:3px}p{line-height:1.65}footer{margin:20px 0}
@media(max-width:700px){main{padding:12px}header,section{display:block}header{margin-bottom:14px}section>a{width:100%}article{margin-top:10px}h1{font-size:22px}}
</style>
<main><header><h1><kbd>K241</kbd> 망포역 출구 배치</h1><span>출구 번호를 누르면 게임 장면이 열립니다</span></header>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1180 510" aria-label="망포역 주변의 출구 여덟 곳">
<defs><pattern id="p" width="98" height="70" patternUnits="userSpaceOnUse"><rect x="6" y="5" width="84" height="58" fill="#e9efec" rx="8"/></pattern></defs>
<rect width="1180" height="510" fill="url(#p)"/>
<path d="M0 229H1180V365H0Z M392 0H451V230H392Z M329 364H395V510H329Z" fill="#cbd4d9"/>
<path d="M0 296H1180 M362 510V365L421 229V0" stroke="white" fill="none" stroke-width="3" stroke-dasharray="14 10"/>
<path d="M0 332H1180" stroke="#ecaa17" stroke-width="8"/>
<path d="M310 229V365 M468 229V365 M392 210H451 M329 383H395" stroke="#fff" stroke-width="17" stroke-dasharray="4 4"/>
<rect x="503" y="317" width="136" height="30" rx="15" fill="#fff" stroke="#ecaa17" stroke-width="6"/>
<text x="424" y="58" transform="rotate(90 424 58)" style="font-size:19px">영통로</text>
<text x="768" y="268">덕영대로</text><text x="567" y="275" style="font-size:30px;fill:#172e4f">망포역</text>
<text x="99" y="271" style="font-size:17px">← 매탄권선</text><text x="1092" y="271" style="font-size:17px">영통 →</text>
<text x="1085" y="72">↑ 북</text><path d="M921 452h173" stroke="#435362" stroke-width="5"/><text x="1007" y="430" style="font-size:17px">50 m</text>
<g id="exits"></g></svg>
<section><a id="full"><img id="view" alt=""></a><article><div class="bar"><b>지상 입구</b><kbd id="key"></kbd></div><h2 id="heading"></h2><p id="where"></p><p><a id="osm" target="_blank" rel="noopener">OpenStreetMap 입구 좌표 보기 ↗</a></p><small>게임에서 J로 사거리, T로 승강장과 객실을 확인합니다. 사진을 누르면 렌더 원본이 열립니다.</small></article></section>
<footer>© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a> · ODbL &nbsp; | &nbsp; 게임용 위치도입니다. 도로와 건물, 계단 방향은 간략화했습니다. 실제 길찾기에는 현장 표지를 따르세요.</footer></main>
<script>
const data=DATA, el=id=>document.getElementById(id),ns="http://www.w3.org/2000/svg";
for (const n of data){
 let g=document.createElementNS(ns,"g"); g.setAttribute("class","mark");g.setAttribute("role","button");g.setAttribute("aria-label",n.id+"번 출구");g.setAttribute("tabindex",0);
 g.setAttribute("transform","translate("+n.x+" "+n.y+")");
 g.innerHTML='<circle r="22"/><text y="1">'+n.id+'</text>';el("exits").append(g);
 function select(){
 for (let node of el('exits').children)node.setAttribute("aria-pressed",node===g);
 el("heading").textContent="망포역 "+n.id+"번 출구";el("key").textContent="Ctrl + "+n.id;
 el("view").src=el("full").href="release5/exit"+n.id+".png";el("view").alt=el("heading").textContent+" 게임 화면";
 el("where").textContent=(n.id===5||n.id===6?"영통로 북쪽 구간":"덕영대로 "+(n.id<4?"남쪽":"북쪽")+" 보도")+" · "+(n.id>=4&&n.id<=7?"지하보도 연결":"대합실 연결");
 el("osm").href="https://www.openstreetmap.org/node/"+n.osm;
 }
 g.onclick=select;g.onkeydown=e=>{if(["Enter"," "].includes(e.key)){e.preventDefault();select()}};
 if(n.id===5)select()
}
</script></html>"""
(root/'qa/exits.html').write_text(template.replace('DATA',json.dumps(info,separators=(',',':'))),encoding='utf8')
