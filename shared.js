/* FORJA2 · conexión con Supabase y pantalla de acceso (común a la app y al panel) */
(function(){
const SUPABASE_URL='https://irumqetlzwuoxlnuynob.supabase.co';
const SUPABASE_KEY='sb_publishable_yPY2oSL9PtAvjFw0fnjLzQ_CetkTvRq'; // clave pública: segura en el navegador, la protegen las reglas RLS
let RECOVERY=/type=recovery/.test(location.hash)||/type=recovery/.test(location.search)||location.hash==='#nueva-clave';
const sb=window.supabase.createClient(SUPABASE_URL,SUPABASE_KEY,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const norm=s=>String(s??'').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g,'');
const LV=['','Básico','Intermedio','Avanzado'];
const LOGO=s=>`<svg width="${s}" height="${s}" viewBox="0 0 132 132" aria-hidden="true"><rect x="3" y="3" width="126" height="126" rx="30" fill="none" stroke="#C08F5B" stroke-width="5"/><rect x="40" y="30" width="13" height="72" rx="3" fill="#F3EEE6"/><rect x="40" y="30" width="54" height="13" rx="3" fill="#F3EEE6"/><rect x="40" y="60" width="38" height="13" rx="3" fill="#F3EEE6"/></svg>`;
const WORD=`FORJA<span style="color:#E2B98A;letter-spacing:0;margin-left:-.21em;font-variant-numeric:lining-nums;font-feature-settings:'lnum' 1">2</span>`;
const css=`.au{min-height:100vh;display:grid;place-items:center;padding:24px 18px;background:radial-gradient(90% 50% at 100% 0%,#241A12 0%,transparent 60%),#0B0B0C;color:#F3EEE6;font-family:Sora,system-ui,sans-serif}
.au .box{width:min(420px,100%)}.au .br{display:flex;align-items:center;gap:12px;font-family:'Cormorant Garamond',serif;font-weight:600;font-size:30px;letter-spacing:.22em}
.au .lm{font-family:'Cormorant Garamond',serif;font-style:italic;font-size:22px;color:#E2B98A;margin:8px 0 28px}
.au .tb{display:grid;grid-template-columns:1fr 1fr;gap:6px;padding:5px;border-radius:24px;background:#161514;border:1px solid rgba(243,238,230,.08);margin-bottom:18px}
.au .tb button{height:42px;border-radius:20px;border:0;background:transparent;color:#A39B90;font:600 14px Sora,sans-serif;cursor:pointer}
.au .tb button[aria-selected=true]{background:#F3EEE6;color:#0B0B0C}
.au label.f{display:block;font-size:12px;color:#A39B90;margin-bottom:12px}
.au input.i{display:block;width:100%;box-sizing:border-box;height:52px;margin-top:6px;border-radius:16px;border:1px solid rgba(243,238,230,.16);background:#161514;color:#F3EEE6;padding:0 16px;font:16px Sora,sans-serif}
.au input.i:focus{outline:2px solid #E2B98A;outline-offset:1px}
.au .acpt{display:flex;gap:10px;align-items:flex-start;font-size:13px;color:#C9C0B4;margin:4px 0 16px;line-height:1.45}
.au .acpt input{width:22px;height:22px;flex:none;accent-color:#C08F5B;margin:0}
.au .acpt a{color:#E2B98A}
.au .go{width:100%;height:54px;border-radius:27px;border:0;background:#F3EEE6;color:#0B0B0C;font:600 15px Sora,sans-serif;cursor:pointer}
.au .go:disabled{opacity:.5}
.au .lnk{background:none;border:0;color:#E2B98A;font:13px Sora,sans-serif;text-decoration:underline;cursor:pointer;padding:12px 0;display:block;margin:4px auto 0}
.au .msg{font-size:13px;padding:12px 14px;border-radius:14px;margin-bottom:14px;line-height:1.45}
.au .msg.e{background:rgba(232,165,152,.14);color:#F0B8AD}.au .msg.o{background:rgba(192,143,91,.15);color:#E2B98A}`;
const st=document.createElement('style');st.textContent=css;document.head.appendChild(st);
const ERR=m=>{m=String(m||'');
 if(/Invalid login/i.test(m))return'Email o contraseña incorrectos.';
 if(/Email not confirmed/i.test(m))return'Tienes que confirmar tu email. Revisa tu bandeja de entrada (y la de spam).';
 if(/already registered|already been registered/i.test(m))return'Ese email ya tiene cuenta. Entra con tu contraseña.';
 if(/Password should be/i.test(m))return'La contraseña debe tener al menos 8 caracteres.';
 if(/rate limit/i.test(m))return'Demasiados intentos. Espera unos minutos.';
 if(/fetch|network/i.test(m))return'Sin conexión. Revisa tu internet.';
 return m};
function authScreen(root,{title}){
 let mode='in';
 const draw=(msg='',kind='e')=>{root.innerHTML=`<div class="au"><div class="box">
 <div class="br">${LOGO(40)}${WORD}</div><div class="lm">La fuerza se construye.</div>
 ${title?`<p style="margin:-14px 0 20px;color:#A39B90;font-size:13px">${esc(title)}</p>`:''}
 <div class="tb" role="tablist"><button role="tab" aria-selected="${mode==='in'}" data-m="in">Entrar</button><button role="tab" aria-selected="${mode==='up'}" data-m="up">Crear cuenta</button></div>
 ${msg?`<div class="msg ${kind}" role="alert">${esc(msg)}</div>`:''}
 <form id="af" novalidate>
 ${mode==='up'?'<label class="f">Nombre y apellidos<input class="i" id="an" autocomplete="name" required></label>':''}
 <label class="f">Email<input class="i" id="ae" type="email" autocomplete="email" inputmode="email" required></label>
 ${mode!=='reset'?`<label class="f">Contraseña<input class="i" id="ap" type="password" autocomplete="${mode==='up'?'new-password':'current-password'}" minlength="8" required></label>`:''}
 ${mode==='up'?'<label class="acpt"><input type="checkbox" id="ac"><span>He leído y acepto la <a href="privacidad.html" target="_blank" rel="noopener">política de privacidad</a>: mis entrenamientos y pesos se guardan para que mi entrenador haga el seguimiento.</span></label>':''}
 <button class="go" id="ag">${mode==='in'?'Entrar':mode==='up'?'Crear mi cuenta':'Enviarme el enlace'}</button></form>
 ${mode==='in'?'<button class="lnk" data-m="reset">He olvidado mi contraseña</button>':''}
 ${mode==='reset'?'<button class="lnk" data-m="in">Volver</button>':''}
 </div></div>`;
 root.querySelectorAll('[data-m]').forEach(b=>b.onclick=()=>{mode=b.dataset.m;draw()});
 root.querySelector('#af').onsubmit=async ev=>{ev.preventDefault();const g=root.querySelector('#ag');
  const email=root.querySelector('#ae').value.trim(),pw=root.querySelector('#ap')?.value||'';
  if(!email)return draw('Escribe tu email.');
  g.disabled=true;g.textContent='Un momento…';
  try{
   if(mode==='in'){const{error}=await sb.auth.signInWithPassword({email,password:pw});if(error)throw error}
   else if(mode==='up'){const nombre=root.querySelector('#an').value.trim();
    if(!nombre)return draw('Escribe tu nombre.');if(pw.length<8)return draw('La contraseña debe tener al menos 8 caracteres.');
    if(!root.querySelector('#ac').checked)return draw('Tienes que aceptar la política de privacidad.');
    const{data,error}=await sb.auth.signUp({email,password:pw,options:{data:{nombre,acepta:true},emailRedirectTo:location.origin+location.pathname}});
    if(error)throw error;
    if(!data.session){mode='in';return draw('Cuenta creada. Te hemos enviado un email para confirmarla: ábrelo y después entra aquí.','o')}}
   else{const{error}=await sb.auth.resetPasswordForEmail(email,{redirectTo:location.origin+location.pathname});if(error)throw error;mode='in';return draw('Te hemos enviado un email para cambiar la contraseña.','o')}
  }catch(e){draw(ERR(e.message))}
 };
 };draw();
}
function newPassScreen(root,done){
 root.innerHTML=`<div class="au"><div class="box"><div class="br">${LOGO(40)}${WORD}</div><div class="lm">Nueva contraseña</div>
 <form id="np"><label class="f">Contraseña nueva<input class="i" id="p1" type="password" autocomplete="new-password" minlength="8"></label><div id="nm"></div><button class="go">Guardar</button></form></div></div>`;
 root.querySelector('#np').onsubmit=async e=>{e.preventDefault();const p=root.querySelector('#p1').value;
  if(p.length<8){root.querySelector('#nm').innerHTML='<div class="msg e">Mínimo 8 caracteres.</div>';return}
  const{error}=await sb.auth.updateUser({password:p});if(error){root.querySelector('#nm').innerHTML=`<div class="msg e">${esc(ERR(error.message))}</div>`;return}
  history.replaceState(null,'',location.pathname);done()};
}
/* Arranque: muestra el acceso o llama a onReady(user, perfil) */
async function start(root,onReady,opts={}){
 let started=false;
 const go=async session=>{
  if(RECOVERY&&session){return newPassScreen(root,()=>{RECOVERY=false;go(session)})}
  if(!session){started=false;return authScreen(root,opts)}
  if(started)return;started=true;
  let{data:perfil,error}=await sb.from('perfiles').select('*').eq('id',session.user.id).maybeSingle();
  if(error){root.innerHTML=`<div class="au"><div class="box"><div class="msg e">No se pudo cargar tu perfil: ${esc(ERR(error.message))}</div><button class="go" onclick="location.reload()">Reintentar</button></div></div>`;return}
  if(perfil&&!perfil.acepta_privacidad&&session.user.user_metadata?.acepta){await sb.rpc('actualizar_mi_perfil',{p_nombre:perfil.nombre||session.user.user_metadata?.nombre||'',p_acepta:true});perfil.acepta_privacidad=new Date().toISOString()}
  onReady(session.user,perfil||{id:session.user.id,email:session.user.email,nombre:'',rol:'alumno'});
 };
 sb.auth.onAuthStateChange((ev,session)=>{if(ev==='SIGNED_OUT'){started=false;authScreen(root,opts)}else if(ev==='PASSWORD_RECOVERY'){RECOVERY=true;started=false;go(session)}else if(ev==='SIGNED_IN')go(session)});
 const{data}=await sb.auth.getSession();go(data.session);
}
window.F2={sb,esc,norm,LV,LOGO,WORD,ERR,start,logout:()=>sb.auth.signOut()};
})();
