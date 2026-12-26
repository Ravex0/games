#!/usr/bin/env bash
set -euo pipefail
d=ravex-web/public; mkdir -p $d
cat > ravex-web/wrangler.jsonc <<'E'
{ "name": "ravex", "compatibility_date": "2026-12-01", "assets": { "directory": "./public" } }
E
cat > $d/favicon.svg <<'E'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="14" fill="#1f1418"/><path d="M14 10H24V54L14 48Z" fill="#ff5c7a"/><path d="M24 10H42L52 20H24Z" fill="#ff8fa3"/><path d="M52 20V30L42 38V24L38 20Z" fill="#e0365a"/><path d="M24 30H42V38H24Z" fill="#ff5c7a"/><path d="M29 38H41L53 54H41Z" fill="#b92547"/></svg>
E
cat > $d/index.html <<'E'
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Ravex - Minecraft mods</title><link rel="icon" href="favicon.svg">
<style>
:root{--bg:#16181c;--card:#26292f;--btn:#34363c;--line:#42444a;--text:#b0bac5;--hi:#fff;--brand:#ff5c7a}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.5 Inter,system-ui,sans-serif}
a{color:var(--hi);text-decoration:none}.wrap{max-width:1200px;margin:auto;padding:16px}
nav{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.logo{display:flex;gap:8px;align-items:center;font-size:22px;font-weight:800;margin-inline-end:auto}
.btn,select,input{background:var(--btn);color:var(--hi);border:0;border-radius:12px;padding:9px 14px;font:600 14px inherit;font-family:inherit}
.btn{cursor:pointer;display:inline-block}.btn:hover{filter:brightness(1.2)}.on,.go{background:var(--brand);color:#1f1418}
.cols{display:grid;grid-template-columns:260px minmax(0,1fr);gap:16px;margin-top:16px}@media(max-width:800px){.cols{grid-template-columns:1fr}}
.card{background:var(--card);border-radius:16px;padding:16px;margin-bottom:12px;overflow-wrap:anywhere}.card img{max-width:100%}
.row{display:flex;gap:14px;align-items:flex-start}.row>img{width:80px;height:80px;border-radius:14px;background:var(--btn)}.row h2{margin:0;font-size:18px;color:var(--hi)}
aside select,.full{width:100%;margin-bottom:10px}.tag{display:inline-block;background:var(--btn);border-radius:99px;padding:1px 9px;margin:4px 4px 0 0;font-size:12px}
footer{border-top:1px solid var(--line);margin-top:32px;padding-top:16px;text-align:center;font-size:13px}
</style></head><body><div class="wrap">
<nav><a class="logo" href="#/mod"><img src="favicon.svg" width="34" alt="">Ravex</a><span id="tabs"></span></nav>
<main id="main"></main>
<footer><p>Data and files come from <a href="https://modrinth.com">Modrinth</a>. Ravex is not affiliated with or endorsed by Modrinth. Projects belong to their authors.</p><p>NOT AN OFFICIAL MINECRAFT SERVICE. NOT APPROVED BY OR ASSOCIATED WITH MOJANG OR MICROSOFT.</p><a href="https://github.com/Ravex0/games">Source code</a></footer></div>
<script src="https://cdn.jsdelivr.net/npm/marked@12.0.2/marked.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/dompurify@3.2.6/dist/purify.min.js"></script>
<script>
const API='https://api.modrinth.com/v2',cache=new Map(),$=s=>document.querySelector(s);
const TYPES={mod:'Mods',modpack:'Modpacks',resourcepack:'Resource Packs',shader:'Shaders'};
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const url=u=>/^https:\/\//.test(u)?esc(u):'#';
const f={q:'',v:'',l:'',s:'relevance',page:0};let type='mod',seq=0,versions=[],timer;
async function api(path){
  if(cache.has(path))return cache.get(path);
  const r=await fetch(API+path);
  if(r.status===429)throw Error('Too many requests. Try again in '+(r.headers.get('X-Ratelimit-Reset')||60)+' seconds.');
  if(!r.ok)throw Error(r.status===404?'Not found.':'Modrinth error '+r.status);
  const j=await r.json();cache.set(path,j);setTimeout(()=>cache.delete(path),300000);return j;
}
const fail=(el,e)=>el.innerHTML=`<div class="card">${esc(e.message)}</div>`;
const opts=(list,cur)=>list.map(([v,t])=>`<option value="${esc(v)}"${v===cur?' selected':''}>${esc(t)}</option>`).join('');
async function search(){
  const id=++seq,out=$('#out');if(!out)return;
  const facets=[['project_type:'+type]];if(f.v)facets.push(['versions:'+f.v]);if(f.l)facets.push(['categories:'+f.l]);
  try{
    const d=await api('/search?'+new URLSearchParams({query:f.q,index:f.s,offset:f.page*20,limit:20,facets:JSON.stringify(facets)}));
    if(id!==seq)return;
    out.innerHTML=(d.hits.map(h=>`<a class="card row" style="display:flex" href="#/p/${esc(h.slug)}"><img src="${url(h.icon_url)}" alt=""><div><h2>${esc(h.title)}</h2>by ${esc(h.author)}<div style="color:var(--text)">${esc(h.description)}</div>${(h.display_categories||[]).map(c=>`<span class="tag">${esc(c)}</span>`).join('')}<span class="tag">⤓ ${h.downloads.toLocaleString()}</span></div></a>`).join('')||'<div class="card">No results. Try fewer filters.</div>')
     +`<button class="btn" id="prev"${f.page?'':' hidden'}>Previous</button> <button class="btn" id="next"${(f.page+1)*20<d.total_hits?'':' hidden'}>Next</button>`;
    $('#prev').onclick=()=>{f.page--;search()};$('#next').onclick=()=>{f.page++;search();scrollTo(0,0)};
  }catch(e){if(id===seq)fail(out,e)}
}
function browse(){
  const loaders=type==='mod'||type==='modpack'?['fabric','forge','neoforge','quilt']:[];
  $('#main').innerHTML=`<div class="cols"><aside><div class="card"><select id="v">${opts([['','Any game version'],...versions.map(v=>[v,v])],f.v)}</select>${loaders.length?`<select id="l">${opts([['','Any loader'],...loaders.map(l=>[l,l])],f.l)}</select>`:''}<select id="s">${opts([['relevance','Relevance'],['downloads','Downloads'],['newest','Newest'],['updated','Updated']],f.s)}</select></div></aside><section><input class="full" id="q" placeholder="Search ${TYPES[type].toLowerCase()}..." value="${esc(f.q)}"><div id="out">Loading...</div></section></div>`;
  for(const k of ['v','l','s'])if($('#'+k))$('#'+k).onchange=e=>{f[k]=e.target.value;f.page=0;search()};
  $('#q').oninput=e=>{clearTimeout(timer);timer=setTimeout(()=>{f.q=e.target.value;f.page=0;search()},400)};
  search();
}
async function project(slug){
  const id=++seq,m=$('#main');m.innerHTML='<p>Loading...</p>';
  try{
    const s=encodeURIComponent(slug);
    const [p,team,vs]=await Promise.all([api('/project/'+s),api(`/project/${s}/members`),api(`/project/${s}/version`)]);
    if(id!==seq)return;
    const authors=team.map(t=>esc(t.user.username)).join(', ')||'see the original page';
    m.innerHTML=`<div class="card row" style="margin-top:16px"><img src="${url(p.icon_url)}" alt=""><div><h2>${esc(p.title)}</h2>${esc(p.description)}<br>By ${authors}<br>License: ${esc(p.license?.name||p.license?.id)}<br><a class="btn" href="https://modrinth.com/project/${s}">Original page</a> ${p.source_url?`<a class="btn" href="${url(p.source_url)}">Source</a>`:''}</div></div>
    <div class="cols"><aside><h3>Downloads</h3>${vs.slice(0,30).map(v=>{const x=v.files.find(y=>y.primary)||v.files[0];return x?`<div class="card"><b>${esc(v.version_number)}</b> (${esc(v.version_type)})<br>${esc(v.game_versions.slice(-4).join(', '))}<br>${esc(v.loaders.join(', '))}<br><a class="btn go" href="${url(x.url)}">Download</a></div>`:''}).join('')}</aside><section class="card">${DOMPurify.sanitize(marked.parse(p.body||''))}</section></div>`;
  }catch(e){if(id===seq)fail(m,e)}
}
function route(){
  const [,a,b]=location.hash.split('/');
  if(a==='p'&&b)return project(decodeURIComponent(b));
  const t=Object.hasOwn(TYPES,a)?a:'mod';if(t!==type){type=t;f.q=f.l='';f.page=0}
  $('#tabs').innerHTML=Object.entries(TYPES).map(([k,n])=>`<a class="btn${k===type?' on':''}" href="#/${k}">${n}</a>`).join(' ');
  browse();
}
onhashchange=route;route();
api('/tag/game_version').then(l=>{versions=l.filter(v=>v.version_type==='release').map(v=>v.version);if($('#v'))browse()}).catch(()=>{});
</script></body></html>
E
echo "تم: ravex-web"
