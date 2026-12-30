package de.wcp.tasten;
import java.io.*; import java.lang.reflect.*; import java.net.Socket; import java.util.*;
import com.mhi2.carplay.framework.CarplayBus;
public class TastenTest {
  public static class Ctl { Object fw, dsiCarplay; }
  static int screen = 3200000; static List<String> ruf = new ArrayList<>(); static List<String> bus = Collections.synchronizedList(new ArrayList<>()); static int wahl=0; static boolean wirf=false;
  static Object px(final Class<?> c) { return Proxy.newProxyInstance(TastenTest.class.getClassLoader(), new Class[]{c}, new InvocationHandler(){ public Object invoke(Object p, Method m, Object[] a) throws Throwable {
     String n=m.getName(); if(wirf) throw new RuntimeException("absichtlich");
     if(n.equals("getID")) return screen; if(n.equals("requestUI")) { ruf.add("ui"+a[0]); return null; }
     if(n.equals("setValue")) { wahl++; ruf.add("wechsel"); return null; }
     Class<?> r=m.getReturnType(); if(n.equals("hashCode")) return 1; if(n.equals("toString")) return c.getName(); if(n.equals("equals")) return p==a[0];
     if(r==int.class) return 0; if(r==boolean.class) return false; if(r==long.class) return 0L; if(r.isInterface()) return px(r); return null; }}); }
  static void pruef(String was, boolean ok) { System.out.println((ok?"ok   ":"FEHLER ")+was); if(!ok) System.exit(1); }
  static void conf(String s) throws Exception { File f=File.createTempFile("tasten",".conf"); try(FileWriter w=new FileWriter(f)){w.write(s);} Tasten.conf=f.getPath(); }
  static Socket verbinde(boolean rolle) throws Exception { Socket s=new Socket("127.0.0.1",19810); if(rolle){ byte[] p="role:s:mm-ipod\npid:n:1\n".getBytes(); DataOutputStream o=new DataOutputStream(s.getOutputStream()); o.writeInt(0x43504842); o.writeInt(1); o.writeShort(5); o.write(0); o.write(0); o.writeInt(p.length); o.write(p); o.flush(); }
     final DataInputStream i=new DataInputStream(s.getInputStream()); Thread t=new Thread(){public void run(){ try{ while(true){ i.readInt(); i.readInt(); int ty=i.readShort(); i.readShort(); byte[] b=new byte[i.readInt()]; i.readFully(b); bus.add(Integer.toHexString(ty)+" "+new String(b)); } }catch(Exception e){} }}; t.setDaemon(true); t.start(); Thread.sleep(400); return s; }
  public static void main(String[] x) throws Exception {
    Ctl c=new Ctl(); c.fw=px(de.audi.atip.base.IFrameworkAccess.class); c.dsiCarplay=px(org.dsi.ifc.carplay.DSICarplay.class); Tasten t=new Tasten();
    conf("# Kommentar\r\n1=com.apple.Maps\r\n2 = com.spotify.client \r\n3=boese app;rm\r\n9=com.x.y\r\n\r\nquatsch\r\n");
    pruef("ohne Sitzung -> Audi", !Tasten.taste(0));
    pruef("inputFeatures unveraendert", t.inputFeatures(c,9)==9);
    pruef("Modul fehlt, CarPlay vorn -> nichts tun", Tasten.taste(0) && ruf.isEmpty());
    Thread.sleep(700); /* der Bus laeuft schon seit inputFeatures */ verbinde(false);
    pruef("Verbindung ohne Rolle zaehlt nicht", Tasten.taste(0) && ruf.isEmpty());
    verbinde(true);
    pruef("Taste 1", Tasten.taste(0)); Thread.sleep(200); pruef("Bus "+bus, bus.equals(Arrays.asList("121 app:com.apple.Maps"))); pruef("Ruf "+ruf, ruf.equals(Arrays.asList("ui4")));
    pruef("Taste 2 mit Leerzeichen", Tasten.taste(1)); Thread.sleep(200); pruef("Bus2", bus.get(1).equals("121 app:com.spotify.client"));
    pruef("ungueltiger Eintrag -> Audi", !Tasten.taste(2)); pruef("unbelegt -> Audi", !Tasten.taste(3)); pruef("ausserhalb", !Tasten.taste(8) && !Tasten.taste(-1));
    screen=5; ruf.clear(); bus.clear(); pruef("nicht vorn -> Audi", !Tasten.taste(0) && ruf.isEmpty());
    conf("1=com.apple.Maps\nueberall=1\n"); pruef("ueberall: wechselt", Tasten.taste(0)); pruef(""+ruf, ruf.equals(Arrays.asList("ui4","wechsel")));
    pruef("requestUI(0) -> App", t.requestUI(c,0)==4); pruef("nur einmal", t.requestUI(c,0)==0); pruef("andere unveraendert", t.requestUI(c,1)==1); Thread.sleep(200); pruef("Bus "+bus, bus.size()==2);
    wirf=true; pruef("Ausnahme -> Audi", !Tasten.taste(0)); wirf=false; screen=3200000;
    File aus=File.createTempFile("aus","tasten"); Tasten.aus=aus.getPath(); conf("1=com.apple.Maps\nueberall=1\n"); pruef("abgewaehlt -> Audi", !Tasten.taste(0)); aus.delete(); pruef("wieder gewaehlt", Tasten.taste(0));
    Tasten.conf="/gibt/es/nicht"; pruef("ohne Datei -> Audi", !Tasten.taste(0));
    conf("1=com.apple.Maps\n"); t.stop(c); pruef("nach Ende -> Audi", !Tasten.taste(0));
    Tasten.takt=60; Tasten.zeichen="/tmp/s5/zeichen"; File z=new File(Tasten.zeichen); z.getParentFile().mkdirs(); z.delete(); wirf=true; Tasten.oberflaeche((de.audi.atip.base.IFrameworkAccess)c.fw); Thread.sleep(900); pruef("keine Oberflaeche -> kein Zeichen", !z.exists()); wirf=false; Thread.sleep(150); pruef("noch nicht nach kurzer Zeit", !z.exists()); Thread.sleep(700); pruef("Oberflaeche da -> Zeichen", z.exists());
    System.out.println("alle bestanden"); System.exit(0);
  } }
