// Inputs use the same 1–4 notation as the touch pad and training drills.
const guideTabs=['CONTROLS','BASICS','DIRECTIONAL','SPECIALS','STYLES','COMBOS'];
function guidePage(index){
 guide=(index+guideTabs.length)%guideTabs.length;
 tone(390)
}
function commandPages(){
 return [
   [['1','jab'],['2','cross'],['3','knee'],['4','heel'],['Throw','throw'],['Dash + 2','surge'],['Full meter + ★','burst']],
   [['Down + 1','body'],['Down + 2','lift'],['Down + 3','low'],['Down + 4','sweep'],['Stand up + 4','rise'],['Forward + 2','drive'],['Forward + 4','side']],
   [...specials.map((k,i)=>[roster[i].name+'   ★',k]),['MESA   ★ → 2','ram'],['IRIS   ★ → 4','axe']],
   [...backMoves.map((k,i)=>[roster[i].name+'   Back + 2',k]),['MESA   Throw','cast'],['IRIS   Forward + 2','palm']]
 ]
}
function drawGuide(){
 const muted='#a7bad2',cyan='#6ee2e9',apricot='#ffab79';
 const text=(s,x,y,size=18,color=white,align='left')=>label(s,x,y,size,color,align,false);
 frameBox(fade(view.y,H-view.y,'#0c1323fc','#0a1021f2','#080c18ff'));
 for(let i=0;i<4;i++){
   const x=804+i*68;
   poly('#788eb309',x,view.y,x+46,view.y,x-205,H-view.y,x-251,H-view.y)
 }
 button(47,32,121,44,'‹  BACK',()=>change(guideBack),false,18);
 title('FIELD GUIDE',194,74,50);
 text('ROOFTOP   /   CIRCUIT',1199,84,14,muted,'right');
 line(1210,72,1229,72,red,4);
 guideTabs.forEach((name,i)=>{
   const x=49+i*198,on=guide===i;
   box(x,112,192,52,on?'#f6f1df':'#1e2a40');
   if(on)box(x,160,192,4,red);
   title(name,x+96,145,20,on?ink:'#c0cee4','center');
   hot.push([x,112,192,52,()=>guidePage(i)])
 });
 function section(s,x,y){
   box(x,y-13,4,14,red);text(s,x+14,y,15,apricot)
 }
 function cap(s,x,y,w,c){
   box(x-w/2,y-20,w,32,c+'22');
   text(s,x,y+3,17,c,'center')
 }
 if(!guide){
   section('INPUT MAP',51,208);
   ['PLAYER 1','PLAYER 2','GAMEPAD'].forEach((s,i)=>text(s,[320,447,603][i],208,15,muted,'center'));
   const inputs=[
     ['Move','A   D','←   →','Stick / D-pad'],
     ['Step / crouch','W   S','↑   ↓','Up / Down'],
     ['Punch   1 / 2','F   G','J   K','X  Y   /   □  △'],
     ['Kick   3 / 4','V   B','N   M','A  B   /   ×  ○'],
     ['Throw / special','R   T','I   O','LB / RB'],
     ['Pause','Esc','P','Start']
   ];
   inputs.forEach(([name,p1,p2,pad],i)=>{
     const y=223+i*57;
     box(49,y,660,53,i%2?'#161f33':'#1c2840');
     text(name,70,y+33,19);
     cap(p1,320,y+27,93,apricot);cap(p2,447,y+27,93,cyan);
     text(pad,603,y+33,18,white,'center')
   });
   section('MOVEMENT  /  DEFENSE',753,208);
   const tips=[
     ['Guard','Hold back for highs and mids. Add down for lows.'],
     ['Sidestep','Tap up. Hold down and tap up to reverse.'],
     ['Dash','Double tap forward or back.'],
     ['Low parry','Tap down + forward just before a low strike.'],
     ['Throw break','Press either punch during the clinch.'],
     ['Quick rise','Tap an attack as you land.']
   ];
   tips.forEach(([name,tip],i)=>{
     const y=243+i*57;
     text(name,754,y,18,white);
     text(tip,754,y+23,17,muted)
   });
   text('Forward always means toward your opponent.   Use the touch pad diagonally for a low guard.',53,606,18,cyan)
 }else if(guide===5){
   section('PRACTICE STRINGS',51,208);
   section('TRAINING ROOM',820,208);
   const combos=[
     ['First string','1 → 2 → 3 → 4','Jab, cross, knee, side kick'],
     ['Air carry','↓ + 2 → 1 → 2 → 3 → 4','Practice this in the sixth training drill.'],
     ['Body pressure','↓ + 1 → 2','Go from a body shot into drive.'],
     ['Rook','★ → 2 → 4','Check hook, cross, high arc'],
     ['Iris','Forward + 2 → 3 → 4','Still palm, half moon, sunfall']
   ];
   combos.forEach(([name,cmd,tip],i)=>{
     const y=223+72*i;
     box(49,y,724,67,i%2?'#161f33':'#1c2840');
     title(name.toUpperCase(),70,y+41,21);
     text(cmd,312,y+28,20,apricot);text(tip,312,y+52,17,muted)
   });
   [['C','Cycle guided drills'],['Q','Change the dummy'],['E','Restart position'],['F3','Show hitboxes'],['H','Open this guide']].forEach(([key,action],i)=>{
     cap(key,852,254+i*51,62,cyan);text(action,905,257+i*51,18)
   });
   text('INPUT BUFFER',821,529,15,muted);
   title(options[3][1][cfg[3]],821,570,32);
   text('Tap the next button as you connect. Use Forward + 1 for your special when your meter is full.',52,608,18,cyan)
 }else{
   const levels={H:['HIGH',cyan],M:['MID','#ffce87'],L:['LOW','#ff8c8c'],T:['THROW','#d5b3ff']};
   const cols=[71,336,606,741,852,964,1077,1180];
   const headers=['COMMAND','MOVE','LEVEL','START','ACTIVE','RECOVER','BLOCK','DMG'];
   headers.forEach((s,i)=>text(s,cols[i],208,15,muted,i<2?'left':'center'));
   commandPages()[guide-1].forEach(([cmd,key],i)=>{
     const [name,,level,start,active,recover,dmg,,block]=moves[key];
     const [tag,c]=levels[level],y=222+i*49;
     box(49,y,1182,46,i%2?'#151f34':'#1b2840');
     box(49,y,3,46,c);
     text(cmd,71,y+30,18,apricot);text(name,336,y+30,19);
     cap(tag,606,y+27,96,c);
     [start,active,recover,level==='T'?'—':block>0?'+'+block:block,dmg].forEach((s,j)=>{
       text(s,cols[3+j],y+30,19,j===3&&block<0?'#ff9d95':j===4?cyan:white,'center')
     })
   });
   const notes=[
     'Throw with 1 + 3 or the throw button. Use ★ at full meter for Overdrive.',
     'Hold down briefly, release it and press 4 to attack as you stand.',
     '★ uses your special below full meter. Forward + 1 always uses your special. Follow up on contact.',
     'Each fighter has a unique Back + 2. Mesa and Iris also replace standard commands.'
   ];
   text(notes[guide-1],53,603,18,white);
   text('Timing in frames at 60 FPS. Negative block means your rival recovers first. Damage is before bonuses.',53,631,16,muted)
 }
 line(49,651,1230,651,'#354056',1);
 text('←  →    CHANGE PAGE         ESC    BACK',54,691,16,muted);
 button(954,662,72,44,'‹',()=>guidePage(guide-1));
 title('0'+(guide+1)+'   /   06',1091,692,20,white,'center');
 button(1157,662,72,44,'›',()=>guidePage(guide+1))
}
