import {$,element} from './core/dom.js';
import {modules} from './core/modules.js';
import {mountNavigation,markActive,closeMenu} from './components/navigation.js';
import {demoDashboard} from './modules/dashboard/view.js';
function show(id){
  const m=modules.find(x=>x[0]===id)||modules[0]; markActive(m[0]);
  const content=$('content'); content.replaceChildren(element('p','CHITANDA / GESTÃO','eyebrow'),element('h1',m[1]),element('p',m[2],'muted'));
  if(m[0]==='dashboard') content.insertAdjacentHTML('beforeend',demoDashboard());
  else {
    const panel=element('section',undefined,'panel');
    panel.append(element('h2','Módulo em preparação'),element('p',m[2]+'.'),element('p','O registo e a consulta de dados serão implementados com Supabase e permissões no servidor. Nenhum dado é gravado nesta versão.','muted'));
    const button=element('button','Voltar ao painel','primary');button.dataset.go='dashboard';panel.append(button);content.append(panel);
  }
  closeMenu();
}
mountNavigation(show);
$('content').addEventListener('click',e=>{const b=e.target.closest('[data-go]');if(b)show(b.dataset.go);});
$('enter').onclick=()=>{$('welcome').hidden=true;$('app').hidden=false;show('dashboard');};
$('exit').onclick=()=>{$('app').hidden=true;$('welcome').hidden=false;closeMenu();};
