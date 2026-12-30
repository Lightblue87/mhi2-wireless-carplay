package com.mhi2.carplay.rgd;
import java.lang.reflect.*; import java.util.*;
import de.audi.atip.interapp.combi.bap.navi.*;
public class PfeilTest {
  static List<String> log = new ArrayList<>(); static BAPBridge b; static RouteGuidance.State s;
  static void f(String n, Object v) throws Exception { Field x=BAPBridge.class.getDeclaredField(n); x.setAccessible(true); x.set(b,v); }
  static Object leer(Class<?> r){ return r==boolean.class?(Object)false:r==int.class?(Object)0:r==long.class?(Object)0L:null; }
  static void neu() throws Exception { Constructor<BAPBridge> c=BAPBridge.class.getDeclaredConstructor(); c.setAccessible(true); b=c.newInstance(); s=new RouteGuidance.State();
    CombiBAPServiceNavi p=(CombiBAPServiceNavi)Proxy.newProxyInstance(PfeilTest.class.getClassLoader(),new Class[]{CombiBAPServiceNavi.class},(o,m,a)->{
      if(m.getName().equals("updateManeuverDescriptor")) { Object d=((Object[])a[0])[0]; log.add("P"+feld(d,"main")+"/"+feld(d,"direction")); }
      else if(m.getName().equals("updateDistanceToNextManeuver")) log.add("E"+a[0]+(((Object)a[1]).equals(1)?"x0,1km":"")); return leer(m.getReturnType()); });
    f("appConnectorNavi",p); f("initialized",true); f("bapSessionStarted",true); }
  static String feld(Object d,String n) throws Exception { for(Field x:d.getClass().getDeclaredFields()) if(!Modifier.isStatic(x.getModifiers())&&x.getName().toLowerCase().startsWith(n.substring(0,4))){x.setAccessible(true);return ""+x.get(d);} StringBuilder t=new StringBuilder(); for(Field x:d.getClass().getDeclaredFields()) t.append(x.getName()).append(' '); return "?"+t; }
  /* Liste als {Platz,Typ,Winkel}..., Entfernung */
  static String bild(int entf, int schmutz, int[]... l) throws Exception { log.clear(); s.clearDirty(); s.routeState=1; s.maneuverCount=l.length; int[] o=new int[l.length];
    for(int i=0;i<l.length;i++){ o[i]=l[i][0]; s.mType[l[i][0]]=l[i][1]; s.mTurnAngle[l[i][0]]=l[i][2]; s.mVer[l[i][0]]=l[i][0]+1; s.mDrivingSide[l[i][0]]=0; s.mJunctionType[l[i][0]]=l[i][1]>=28&&l[i][1]<=46?1:0; }
    if(!Arrays.equals(o,s.maneuverOrder)){ s.maneuverOrder=o; s.markDirty(8|4|0x8000);} if(entf!=s.distManeuverM){ s.distManeuverM=entf; s.markDirty(128);} s.markDirty(schmutz);
    boolean r=b.update(s); String p="-"; for(String z:log) if(z.startsWith("P")) p=z; letzter=p.equals("-")?letzter:p; return letzter+" "+(r?"":"FEHLER"); }
  static String letzter="";
  static final int L=1,R=2,GERADE=3,FOLGE=5;
  static void fall(String was,String ist,String soll){ boolean ok=soll==null||ist.trim().equals(soll); System.out.println((ok?"ok     ":"ANDERS ")+was+": "+ist+(ok?"":"   erwartet "+soll)); if(!ok) schlecht++; } static int schlecht=0;
  public static void main(String[] a) throws Exception {
    neu(); String li=bild(500,0,new int[]{0,L,-90}).trim(); String re=bild(300,0,new int[]{1,R,90}).trim(); neu(); String ge=bild(200,0,new int[]{0,GERADE,0}).trim(); System.out.println("links="+li+" rechts="+re+" geradeaus="+ge);
    neu(); String wt=bild(5000,0,new int[]{2,L,-90}).trim(); fall("links in 5 km: noch kein Pfeil", wt.equals(li)?li:"weiter", "weiter"); fall("  dann 1100 m", bild(1100,0,new int[]{2,L,-90}), wt); fall("  dann 1000 m", bild(1000,0,new int[]{2,L,-90}), li); fall("  schwankt auf 1050 m", bild(1050,0,new int[]{2,L,-90}), li); fall("  dann 400 m", bild(400,0,new int[]{2,L,-90}), li);
    fall("  abgebogen, rechts in 6 km", bild(6000,0,new int[]{3,R,90}), wt); fall("  dann 900 m", bild(900,0,new int[]{3,R,90}), re);
    neu(); bild(2500,0,new int[]{2,22,0}); String aw=letzter; fall("Autobahnausfahrt in 2500 m", aw, wt); bild(1900,0,new int[]{2,22,0}); fall("  dann 1900 m: Pfeil da", letzter.equals(aw)?"nein":"ja", "ja");
    neu(); fall("geradeaus in 200 m, danach links", bild(200,0,new int[]{3,GERADE,0},new int[]{4,L,-90}), ge); fall("  danach links an der Reihe", bild(900,0,new int[]{4,L,-90}), li);
    neu(); bild(20,0,new int[]{5,L,-90}); fall("nach dem Linksabbiegen: Strasse folgen in 3 km", bild(3000,0,new int[]{6,FOLGE,0}), null);  fall("  dann rechts", bild(800,0,new int[]{7,R,90}), re);
    neu(); bild(100,0,new int[]{8,L,-90}); s.mDistance[9]=700; fall("neue Stelle, Entfernung kommt erst spaeter", bild(-1,0,new int[]{9,R,90}), re); fall("  Entfernung da", bild(700,0,new int[]{9,R,90}), re);
    neu(); bild(100,0,new int[]{10,L,-90}); String v=letzter; fall("erste Stelle noch ohne Angaben, zweite rechts", bild(400,0,new int[]{11,-1,-1},new int[]{12,R,90}), li); fall("  Angaben da: links", bild(390,0x8000,new int[]{11,L,-90},new int[]{12,R,90}), li);
    neu(); fall("Kreisverkehr 2. Ausfahrt in 4 km", bild(4000,0,new int[]{13,29,0}), wt); fall("  dann 800 m", bild(800,0,new int[]{13,29,0}), "P21/0"); fall("Ziel in 2 km", bild(2000,0,new int[]{14,12,0}), "P3/0");
    System.out.println(schlecht==0?"PfeilTest: alles bestanden":"PfeilTest: "+schlecht+" anders"); System.exit(schlecht);
  }
}
