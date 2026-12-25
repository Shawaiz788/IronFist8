const backMoves=['weave','scythe','quake','hook','flash'];
const moves={
weave:['Slip cross',2,'M',15,3,18,17,183,-6,8,62],
scythe:['Orbit kick',4,'H',15,4,21,20,224,-9,8,90],
quake:['Fault line',3,'L',22,3,27,20,182,-17,2,76],
hook:['Tide hook',1,'M',16,4,18,16,165,-4,9,45],
flash:['Piercing fist',2,'H',10,2,14,11,185,-2,6,46],
brace:['Breakwater',2,'M',17,3,16,15,186,3,8,48],
cast:['Anchor cast',1,'T',14,2,30,36,133,0,0,95],
ram:['Harbor rush',1,'M',20,3,21,20,190,-10,6,135],
crescent:['Half moon',3,'M',14,3,18,16,190,-6,6,54],
palm:['Still palm',1,'H',11,2,15,11,172,0,8,45],
axe:['Sunfall',4,'M',18,3,25,22,208,-12,5,109],
rise:['Rising heel',4,'M',12,3,15,12,175,-4,6,62],
surge:['Rush strike',2,'M',20,3,20,19,188,-8,6,123],
// name, limb, level, startup, active, recovery, damage, reach, on block, on hit, push
jab:['Jab',1,'H',10,2,12,7,160,1,7,60],
cross:['Cross',2,'H',12,3,16,12,176,-4,6,76],
knee:['Knee',3,'M',14,3,16,14,153,-5,5,86],
heel:['High arc',4,'H',17,4,21,21,212,-8,9,97],
body:['Body shot',1,'M',13,2,15,10,154,-2,5,45],
lift:['Sky hook',2,'M',16,3,25,16,162,-14,0,55],
low:['Shin kick',3,'L',16,3,18,11,179,-12,1,35],
sweep:['Sweep',4,'L',23,4,29,22,204,-22,0,81],
drive:['Drive',2,'M',19,3,22,20,197,-10,7,104],
side:['Side kick',4,'M',18,3,21,17,217,-9,8,115],
throw:['Clinch',1,'T',12,2,28,29,118,0,0,84],
burst:['Overdrive',2,'M',15,5,28,32,222,-16,0,155],
rapid:['Check hook',1,'M',11,3,17,13,164,-6,6,47],
spin:['Wheel kick',4,'M',16,4,20,19,214,-7,7,90],
hammer:['Hammer',2,'M',21,4,23,27,185,-11,8,104]};
const specials=['rapid','spin','hammer','brace','crescent'], chains={brace:{2:'ram'},palm:{3:'crescent'},crescent:{4:'axe'},weave:{3:'knee'},flash:{3:'crescent'},rapid:{2:'cross'},spin:{3:'low'},hammer:{4:'side'},hook:{1:'jab'},lift:{1:"jab"},jab:{2:'cross'},cross:{3:'knee',4:'heel'},body:{2:'drive'},knee:{4:'side'}};

// Stage distances per move. The first value is a committed step while
// winding up. The second is the extra step earned on a clean hit.
// The final column of moves[] specifies the defender's displacement.
const strides={
 jab:[45,23],cross:[59,24],knee:[68,31],heel:[56,24],body:[41,18],
 lift:[55,27],low:[32,11],sweep:[39,15],drive:[88,38],side:[77,36],
 weave:[64,25],scythe:[63,28],quake:[46,19],hook:[47,21],flash:[54,20],
 brace:[44,20],cast:[24,13],ram:[108,42],crescent:[53,21],palm:[45,17],
 axe:[55,28],rise:[43,23],surge:[104,46],throw:[23,10],burst:[96,43],
 rapid:[40,19],spin:[72,31],hammer:[62,32]
};
const hitStop={light:6,heavy:9,burst:12};
function activeFrame(p){
 const m=moves[p.at];return !!m&&p.age>=m[3]&&p.age<m[3]+m[4]
}
function stepIntoStrike(p,o){
 const m=moves[p.at];
 if(!m||p.age>m[3])return;
 // Load the rear foot, accelerate the hips, plant before the active frame.
 const ease=x=>{x=clamp((x-.08)/.87,0,1);return x*x*(3-2*x)};
 const delta=strides[p.at][0]*(ease(p.age/m[3])-ease((p.age-1)/m[3]));
 const angle=tracking.has(p.at)?facing(p,o):p.aim;
 const plant=m[2]==='T'?115:p.at==='knee'?134:m[1]>2?173:144;
 const room=Math.min(plant,Math.max(115,(p.stepStart||130)-21));
 const stride=Math.min(delta,Math.max(0,distance(p,o)-room));
 p.x+=p.face*stride*cos(angle);p.z=clamp(p.z+stride*sin(angle),-160,160)
}
// Momentum is attached to each fighter, independent of a cancelled move.
// Both impulses pause during hitstop. A blocked attack only nudges the guard.
function transferMomentum(p,o,key,guard){
 const angle=facing(p,o),x=p.face*cos(angle),z=sin(angle);
 const shove=moves[key][10]*(guard?.24:1);
 const space=(p.face>0?1208-o.x:o.x-72)/Math.max(.001,abs(x));
 const travel=Math.max(0,Math.min(shove,space));
 const follow=guard?0:Math.min(strides[key][1],Math.max(0,distance(p,o)-115+travel));
 const duration=guard?7:shove>82?15:11;
 o.momentum={x:x*travel,z:z*travel,age:0,duration,follow:false};
 p.momentum=follow?{x:x*follow,z:z*follow,age:0,duration,follow:true}:null;
 return space<shove
}
function continueMomentum(p){
 const v=p.momentum;
 if(!v)return;
 const curve=t=>v.follow?t*t*(3-2*t):1-(1-t)**2;
 const fraction=curve((v.age+1)/v.duration)-curve(v.age/v.duration);
 p.x+=v.x*fraction;
 p.z=clamp(p.z+v.z*fraction,-160,160);
 if(++v.age>=v.duration){
   if(v.slam){
     p.y=p.vy=p.airTime=p.pitch=0;
     p.splat=23;p.stun=Math.max(p.stun,23);shake=8;
     playClip('hit',.38,.65)
   }
   p.momentum=null
 }
}
