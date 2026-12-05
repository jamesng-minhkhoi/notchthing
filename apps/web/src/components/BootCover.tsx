/**
 * First-load timing. Plain inline script, run during HTML parse, so it never waits for hydration
 * and never enters React's tree (no hydration mismatch). Once per session (sessionStorage).
 *
 * Home (board "Logo 2 loader, then C as the notch entrance"): sets data-boot="logo", which keeps the
 * hero screen dark while the logo wakes up and jumps into the notch (HeroBoot.tsx + motion.css, 2.95s).
 * When the page is ready (fonts + the hero image) and the jump's animation has ended, "land" swells the notch and
 * starts the screen wake; 180ms later data-boot goes and HeroCycle plays the notch entrance. A click,
 * tap, key or wheel lands at once; a 4.5s timer always ends it. Reduced motion: 1.2s, fades only.
 *
 * Other pages: paper + spinner after 150ms, held at least 400ms once shown, faded when ready, gone by 2.4s.
 */
const script = `(function(){try{
var d=document,h=d.documentElement,w=window;
if(sessionStorage.getItem("nt-boot"))return;sessionStorage.setItem("nt-boot","1");
var t0=performance.now();
function ready(go){function run(){var img=d.querySelector("img.hero-img");var p=[d.fonts?d.fonts.ready:null];
if(img&&!img.complete)p.push(new Promise(function(r){img.addEventListener("load",r);img.addEventListener("error",r);}));
Promise.all(p).then(go,go);}
if(d.readyState==="loading")d.addEventListener("DOMContentLoaded",run);else run();}
if(location.pathname==="/"){
var reduce=w.matchMedia&&w.matchMedia("(prefers-reduced-motion: reduce)").matches,done=false,isReady=false,arrived=false,ev=["pointerdown","keydown","wheel","touchstart"];
function land(){if(done)return;done=true;ev.forEach(function(e){w.removeEventListener(e,land,true);});
h.setAttribute("data-boot","land");setTimeout(function(){h.removeAttribute("data-boot");},reduce?0:180);}
function check(){if(isReady&&arrived)land();}
h.setAttribute("data-boot","logo");
ev.forEach(function(e){w.addEventListener(e,land,{capture:true,passive:true});});
d.addEventListener("animationend",function(e){if(e.animationName==="boot-jump"){arrived=true;check();}});
if(reduce)setTimeout(function(){arrived=true;check();},1200);
ready(function(){isReady=true;check();});
setTimeout(land,4500);return;}
var c=d.createElement("div");c.className="boot";c.setAttribute("aria-hidden","true");c.innerHTML='<span class="m1-spinner"></span>';
d.body.appendChild(c);h.setAttribute("data-boot","on");
var ended=false;function gone(){h.removeAttribute("data-boot");if(c.parentNode)c.parentNode.removeChild(c);}
function lift(){if(ended)return;ended=true;var e=performance.now()-t0;if(e<150){gone();return;}
setTimeout(function(){c.classList.add("is-lift");h.removeAttribute("data-boot");setTimeout(gone,300);},Math.max(0,550-e));}
ready(lift);setTimeout(lift,900);setTimeout(gone,2400);
}catch(e){}})();`;

export function BootCover() {
  return <script dangerouslySetInnerHTML={{ __html: script }} />;
}
