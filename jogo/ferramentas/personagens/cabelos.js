// Cabelos: h = base, s = sombra, l = luz. O contorno preto é automático.
// Coluna 3 da grade = primeira coluna da cabeça. "y" = linha onde a grade começa, contada do topo da cabeça.
const lado=(n,s)=>Array(n).fill(s);
const topoFrente=['.....hhhhhhhh.....','....hhllllhhhh....','...hhllllllhhhh...','...hhllhhhhhhhh...','...hhhhhhhhhhhh...','...hhhhhhhhhhhh...','...hhhhhhhhhhhs...'];
const topoLado=['.....hhhhhhhhh....','....hhllllhhhhh...','...hhlllllhhhhhh..','...hhllhhhhhhhhh..','...hhhhhhhhhhhhh..','...hhhhhhhhhhhhh..','...hhhhhhhhhhhhs..'];
const topoTras=['.....hhhhhhhh.....','....hhhllllhhh....','...hhllllllhhhh...','...hhllhhhhhhhh...',...lado(5,'...hhhhhhhhhhhh...')];
module.exports={
 curto:{
  Down:{y:-2,g:['......h..h.h......',...topoFrente.slice(0,4),'..hhhhhhhhhhhhhh..',...topoFrente.slice(5),'...hhhshhhshhhs...','...hhs.hhs.hhhs...','...hs...h...shs...','...h..........h...']},
  Side:{y:-2,g:['.......h..h.......',...topoLado.slice(0,3),'..hhhllhhhhhhhhh..','...hhhhhhhhhhhhh..','..hhhhhhhhhhhhhh..','...hhhhhhhhhhhhs..','...hhhhhhshhshhh..','..hhhhhhs..hs.hs..','...hhhs.....h.....','....hhs...........','.....hs...........']},
  Up:{y:-2,g:['......h.hh.h......',...topoTras,'..hhhhhhhhhhhhhh..','...shhhhhhhhhhs...','...shhshhhshhhs...','....sh.shs.shs....','.....s..s...s.....']}},
 espetado:{
  Down:{y:-5,g:['.......h...h......','....h..hh.hh..h...','....hh.hhhhh.hh...','..h.hhhhlhhhhhh...','..hhhhlllhhhhhhh..','...hhllllhhhhhhh..','.hhhllllhhhhhhhhh.','..hhhlhhhhhhhhhh..','...hhhhhhhhhhhh...','..hhhhhhhhhhhhhh..','...hhshhhhhshhs...','...hs..hhs..shs...','...h....s.....h...']},
  Side:{y:-5,g:['......h...h.......','..h...hh.hh..h....','..hh.hhhhhh.hh....','...hhhhlhhhhhhh...','.hhhhlllhhhhhhhh..','..hhllllhhhhhhhh..','...hllllhhhhhhhhh.','hhhhhlhhhhhhhhhh..','.hhhhhhhhhhhhhhh..','..hhhhhhhhhhshhh..','hhhhhhhhhs.hs.hs..','.hhhhhs.....s.....','...hhhs...........','..hhhhs...........','.....s............']},
  Up:{y:-5,g:['......h...h.......','...h..hh.hh..h....','...hh.hhhhh.hh....','...hhhhhlhhhh.h...','..hhhhhllhhhhhhh..','..hhhhllllhhhhh...','.hhhhhlllhhhhhhhh.','..hhhhhlhhhhhhhh..','...hhhhhhhhhhhh...','..hhhhhhhhhhhhhh..','.hhhhhhhhhhhhhhhh.','...hhhhhhhhhhhh...','..hhhhhhhhhhhhhh..','...shhhshhhshhs...','...hs.shhs.shsh...','.......ss.........']}},
 longo:{
  Down:{y:-1,g:[...topoFrente,'..hhhhhhshhhhhhh..','..hhhhhs.shhhhhs..','..hhhs.....shhhs..','..hhs.......shhs..','..hh.........hhs..','..hh.........hhs..','..hh.........hhs..','..hhs.......hhhs..','..hhs.......shhs..','..hhs.......shhs..','...hs.......shs...','...s.........s....'],
   tras:{y:9,g:lado(10,'..ssssssssssssss..')}},
  Side:{y:-1,g:[...topoLado,'..hhhhhhhhhhshhh..','..hhhhhhhs..s.hs..','..hhhhhhs....s....','..hhhhhhs.........','..hhhhhhs.........','.hhhhhhhs.........','.hhhhhhhs.........','.hhhhhhs..........','.hhhhhhs..........','.hhhhhhs..........','.hhhhhs...........','.shhhs............','..shs.............']},
  Up:{y:-1,g:[...topoTras,...lado(5,'..hhhhhhhhhhhhhh..'),'..hhlhhhhhhhhlhh..','..hhlhhhshhhhlhh..','..hhhhhhshhhhhhs..','..shhhhhshhhhhhs..','..shhhshhhhshhhs..','...shhshhhhshhs...','....ss.shhs.ss....']}},
 rabo:{
  Down:{y:-1,g:[...topoFrente,'...hhhhhhhshhhh...','...hhhhhs...shs...','...hhs.......hs...','...hs.........h...','...h..........h...','...h..............'],
   tras:{y:-3,g:['...........hhh....','..........hhhhh...','..........hhhhhh..','............hhhhh.','.............hhhh.',...lado(5,'..............hhh.'),'..............hhs.','...............s..']}},
  Side:{y:-3,g:['..hhh.............','.hhhhh............','.hhhhhhhhhhhhh....','hhhhhhllllhhhhh...','hhhshhlllhhhhhhh..','hhhshhllhhhhhhhh..','hhh.hhhhhhhhhhhh..','hhh.hhhhhhhhhhhh..','hhh.hhhhhhhhhhhs..','hhs.hhhhhhhhshhh..','hhs.hhhhs...ss.hs.','hhs..hhs..........','hhs...hs..........','.hs...............','.hs...............','..s...............']},
  Up:{y:-3,g:['.......hhhh.......','......hhllhh......','.....hhhllhhhh....','....hhhhllhhhh....','...hhhhhllhhhhh...','...hhhshllhshhh...','...hhhshlhhshhh...',...lado(5,'...hhhshhhhshhh...'),'...shhshhhhshhs...','....shshhhhshs....','......shhhhs......','......shhhhs......','......shhhhs......','.......shhs.......','.......shhs.......','........ss........']}},
 chanel:{
  Down:{y:-1,g:[...topoFrente,'..hhhhhhhhhhhhhh..','..hhhhhhhhhhhhhs..','..hhs........shs..','..hhs........shs..','..hhs........shs..','..hhs........shs..','...hhs......shs...']},
  Side:{y:-1,g:[...topoLado,'..hhhhhhhhhhhhhh..','..hhhhhhhhhhhhhs..','..hhhhhhhhs.......','..hhhhhhhs........','..hhhhhhhs........','..shhhhhhs........','...sshhhs.........']},
  Up:{y:-1,g:[...topoTras,...lado(4,'..hhhhhhhhhhhhhh..'),'..shhhhhhhhhhhhs..','...ssshhhhhhsss...']}},
 capuz:{
  Down:{y:-3,g:['........hh........','......hhllhh......','....hhhllllhhh....','...hhhllllhhhhh...','..hhhhlllhhhhhhh..','..hhhhhhhhhhhhhh..','..hhhhhhhhhhhhhh..','..hhhhssssssshhh..','..hhssssssssssss..','..hhss......sshh..','..hhs........shh..','..hhs........shh..','..hhs........shh..','..hhs........shh..','..hhhs......shhh..','...hhhhhhhhhhhh...','....hhhhhhhhhh....']},
  Side:{y:-3,g:['....hh............','...hhhhhhhhhh.....','...hhhllllhhhhh...','..hhhlllllhhhhhh..','..hhhlllhhhhhhhh..','..hhhhhhhhhhhhhs..','..hhhhhhhhhhhsss..','..hhhhhhhhhsssss..','..hhhhhhhhss......','..hhhhhhhhs.......','..hhhhhhhs........','..hhhhhhhs........','..hhhhhhhs........','...hhhhhhhs.......','...hhhhhhhhhhs....','....hhhhhhhhhhh...','.....hhhhhhhhh....']},
  Up:{y:-3,g:['........hh........','......hhllhh......','....hhhllllhhh....','...hhhhllllhhhh...','..hhhhhhllhhhhhh..',...lado(8,'..hhhhhhhhhhhhhh..'),'..shhhhhhhhhhhhs..','..shhhhhhhhhhhhs..','...shhhhhhhhhhs...','....hhhhhhhhhh....']}},
};
