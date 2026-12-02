// Helpers para o Protheus WebApp (shadow DOM). Injetar na página e chamar pelas funções window.__*
window.__all=function(root,acc){root.querySelectorAll('*').forEach(e=>{if(e.tagName==='INPUT'||e.tagName==='TEXTAREA')acc.push(e);if(e.shadowRoot)__all(e.shadowRoot,acc)});return acc};
window.__els=function(root,acc){root.querySelectorAll('*').forEach(e=>{acc.push(e);if(e.shadowRoot)__els(e.shadowRoot,acc)});return acc};
// foca e seleciona o input que contém o ponto (x,y); depois: tecla Delete e digitar
window.__fld=function(x,y){const I=__all(document,[]).filter(i=>{const r=i.getBoundingClientRect();return i.offsetParent!==null&&getComputedStyle(i).visibility==='visible'&&x>=r.x&&x<=r.x+r.width&&y>=r.y&&y<=r.y+r.height})[0];if(!I)return 'nofield';I.focus();I.setSelectionRange&&I.setSelectionRange(0,I.value.length);return 'ok:'+I.value};
// botões/itens visíveis cujo texto casa com a regex -> "texto@x,y"
window.__btn=function(re){return __els(document,[]).filter(e=>e.offsetParent!==null&&re.test(e.textContent.trim())&&e.textContent.trim().length<60&&(e.children.length===0||e.tagName==='BUTTON')).map(e=>{const r=e.getBoundingClientRect();return e.textContent.trim()+'@'+Math.round(r.x+r.width/2)+','+Math.round(r.y+r.height/2)}).join(' | ')};
// x central e largura da coluna de grid pelo cabeçalho
window.__col=function(name){const th=__els(document,[]).filter(e=>e.tagName==='TH'&&e.offsetParent!==null&&e.textContent.trim()===name)[0];if(!th)return 'nocol';const r=th.getBoundingClientRect();return Math.round(r.x+r.width/2)+','+Math.round(r.width)};
// y da linha visível que tem uma célula igual a p
window.__ry=function(p){const tr=__els(document,[]).filter(e=>e.tagName==='TR'&&e.offsetParent!==null).find(tr=>Array.from(tr.querySelectorAll('td')).some(td=>td.textContent.trim()===p));if(!tr)return -1;const r=tr.getBoundingClientRect();return Math.round(r.y+r.height/2)};
// linhas visíveis cujo texto casa com re -> "c1|c2|...@y"
window.__rows=function(re,n){return __els(document,[]).filter(e=>e.tagName==='TR'&&e.offsetParent!==null).map(tr=>Array.from(tr.querySelectorAll('td')).map(x=>x.textContent.trim()).slice(0,n||10).join('|')+'@'+Math.round(tr.getBoundingClientRect().y+tr.getBoundingClientRect().height/2)).filter(t=>re.test(t)).join('\n')};
// linha selecionada no browse
window.__sel=function(){return __els(document,[]).filter(e=>e.tagName==='TR'&&e.offsetParent!==null&&/^selected-row/.test(e.className)).map(tr=>Array.from(tr.querySelectorAll('td')).map(x=>x.textContent.trim()).slice(0,6).join('|')).join('\n')};
// texto de diálogos de Help (Help:/Problema:/Solução:)
window.__help=function(){return __els(document,[]).filter(e=>e.offsetParent!==null&&/^(Problema:|Solu)/.test(e.textContent.trim())).map(h=>(h.parentElement||h).textContent.replace(/\s+/g,' ').trim().slice(0,300)).join('\n')};
// conteúdo de textareas visíveis (ex.: XML no monitor NF-e, logs)
window.__txt=function(){return __all(document,[]).filter(i=>i.tagName==='TEXTAREA'&&i.offsetParent!==null).map(t=>t.value).join('\n---\n')};
'helpers ok';
