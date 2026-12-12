import {$,element} from '../core/dom.js';
import {modules} from '../core/modules.js';
export function closeMenu(){ $('sidebar').classList.remove('open'); $('menu').setAttribute('aria-expanded','false'); }
export function mountNavigation(onNavigate) {
  for(const [id,title] of modules){const b=element('button',title); b.dataset.id=id; b.addEventListener('click',()=>onNavigate(id)); $('nav').append(b);}
  $('menu').onclick=()=>{const open=$('sidebar').classList.toggle('open'); $('menu').setAttribute('aria-expanded',String(open));};
  document.addEventListener('keydown',e=>{if(e.key==='Escape')closeMenu();});
}
export function markActive(id){for(const b of $('nav').querySelectorAll('button')){b.classList.toggle('active',b.dataset.id===id); if(b.dataset.id===id)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current');}}
