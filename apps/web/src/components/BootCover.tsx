/**
 * First-load cover (R8Loader option A, "Notch wake"). Plain inline script, run during HTML parse,
 * so it never waits for hydration and never enters React's tree (no hydration mismatch).
 *
 * - Once per session (sessionStorage). Ready = fonts + the hero image (home) or the DOM (other pages).
 * - Shows only after 150ms (CSS delay); once shown it holds at least 400ms; the wake starts by 900ms.
 * - Wake: the closed notch widens to the hero notch in 300ms (swap ease) and shows its content,
 *   then the paper fades in 300ms and the hero line rise plays (paused while data-boot is set).
 *   Pages without the hero notch skip the wake: the paper with its spinner just fades.
 * - Reduced motion: no width change, opacity only (motion.css). A 2.4s timer removes everything.
 */
const script = `(function(){try{
var d=document,h=d.documentElement;
if(sessionStorage.getItem("nt-boot"))return;sessionStorage.setItem("nt-boot","1");
var c=d.createElement("div");c.className="boot";c.setAttribute("aria-hidden","true");
c.innerHTML='<div class="boot-notch"><span class="m1-spinner boot-spin"></span><span class="boot-wake"><span class="boot-title"><span class="notch-bars"><i></i><i></i><i></i></span>Weightless</span><span class="boot-time"><span class="boot-ring"></span>18:42</span></span></div>';
d.body.appendChild(c);h.setAttribute("data-boot","on");
var t0=performance.now(),ended=false;
function gone(){h.removeAttribute("data-boot");if(c.parentNode)c.parentNode.removeChild(c);}
function place(){var n=d.querySelector("[data-hero-notch]");if(!n)return;var r=n.getBoundingClientRect();
c.style.setProperty("--boot-x",r.left+r.width/2+"px");c.style.setProperty("--boot-y",r.top+r.height/2+"px");
c.style.setProperty("--boot-w",r.width+"px");c.style.setProperty("--boot-h",r.height+"px");c.style.setProperty("--boot-k",String(r.height/34));}
function wake(){if(ended)return;ended=true;var e=performance.now()-t0;
if(e<150){gone();return;}
setTimeout(function(){place();var hero=d.querySelector("[data-hero-notch]");if(hero)c.classList.add("is-wake");
setTimeout(function(){c.classList.add("is-lift");h.removeAttribute("data-boot");setTimeout(gone,300);},hero?450:0);
},Math.max(0,550-e));}
function ready(){var img=d.querySelector("img.hero-img");var p=[d.fonts?d.fonts.ready:null];
if(img&&!img.complete)p.push(new Promise(function(r){img.addEventListener("load",r);img.addEventListener("error",r);}));
Promise.all(p).then(wake,wake);}
if(d.readyState==="loading")d.addEventListener("DOMContentLoaded",function(){place();ready();});else{place();ready();}
setTimeout(wake,900);setTimeout(gone,2400);
}catch(e){}})();`;

export function BootCover() {
  return <script dangerouslySetInnerHTML={{ __html: script }} />;
}
