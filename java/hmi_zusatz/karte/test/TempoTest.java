package de.wcp.karte;
import java.lang.reflect.*; import java.util.*;
import com.mhi2.carplay.rgd.RouteGuidance;
import org.dsi.ifc.base.*; import org.dsi.ifc.carvehiclestates.*; import org.dsi.ifc.global.CarBCSpeed; import org.osgi.framework.*;
/** Pfeil nach Geschwindigkeit, Anmeldung beim Fahrzeugdienst, Ausfall der Geschwindigkeit. */
public class TempoTest {
  static int schlecht; static DSIListener hoerer;
  static void fall(String w, Object ist, Object soll) { boolean ok=soll.equals(ist); if(!ok) schlecht++; System.out.println((ok?"ok     ":"ANDERS ")+w+": "+ist); }
  static void v(float k) { v(k,1,1,0); }
  static void v(float k,int st,int g,int e) { DynamicVehicleInfoHighFrequent d=new DynamicVehicleInfoHighFrequent(); d.vehicleSpeed=new CarBCSpeed(st,k,e); ((DSICarVehicleStatesListener)hoerer).updateDynamicVehicleInfoHighFrequent(d,g); }
  static boolean n(int m,int typ,boolean vor) { return Pfeil.nah(new RouteGuidance.State(),0,m,typ,vor); }
  public static void main(String[] a) throws Exception {
    final List<String> log=new ArrayList<>();
    final Object dienst=Proxy.newProxyInstance(TempoTest.class.getClassLoader(),new Class[]{DSICarVehicleStates.class},(o,m,x)->{ String s=m.getName(); if(x!=null) for(Object y:x) s+=" "+(y instanceof int[]?Arrays.toString((int[])y):y instanceof DSIListener?"hoerer":y); log.add(s); return null; });
    final Object ref=Proxy.newProxyInstance(TempoTest.class.getClassLoader(),new Class[]{ServiceReference.class},(o,m,x)->m.getName().equals("getProperty")?new Integer(0):m.getName().equals("hashCode")?(Object)1:null);
    BundleContext b=(BundleContext)Proxy.newProxyInstance(TempoTest.class.getClassLoader(),new Class[]{BundleContext.class},(o,m,x)->{ String s=m.getName();
      if(s.equals("getServiceReferences")) return new ServiceReference[]{(ServiceReference)ref}; if(s.equals("getService")) return dienst; if(s.equals("registerService")) { hoerer=(DSIListener)x[1]; log.add("registerService "+x[0]+" "+x[2]); } return null; });
    fall("angemeldet",Tempo.verbinde(b),true); System.out.println("       "+log); fall("genau ein Aufruf am Dienst, nur Zuhoeren",log.size()==2&&log.get(1).equals("setNotification [14] hoerer"),true);
    fall("ohne Fahrwert 1000 m: Pfeil",n(1000,1,false),true); fall("ohne Fahrwert 1001 m",n(1001,1,false),false); fall("ohne Fahrwert Ausfahrt 2000 m",n(2000,8,false),true);
    v(0); fall("nur Stand gemeldet = unbekannt",Tempo.kmh(),-1); v(4); fall("4 km/h noch unbekannt",Tempo.kmh(),-1);
    v(50); fall("50 km/h, 600 m",n(600,1,false),false); fall("50 km/h, 500 m",n(500,1,false),true); fall("50 km/h, Auffahrt 600 m",n(600,9,false),false); fall("50 km/h (Stau), Ausfahrt 1000 m",n(1000,22,false),true); fall("50 km/h, Ziel 3 km",n(3000,12,false),true);
    v(60); fall("60 km/h, 501 m",n(501,2,false),false); v(80); fall("80 km/h, 1000 m",n(1000,2,false),true); fall("80 km/h, 1200 m",n(1200,2,false),false); v(100); fall("100 km/h, 1200 m",n(1200,2,false),false);
    v(130); fall("130 km/h, 2000 m rechts halten",n(2000,14,false),true); v(80); fall("  bremst auf 80, 1800 m: Pfeil bleibt",n(1800,14,true),true); v(40); fall("  40 km/h, 900 m: bleibt",n(900,14,true),true); fall("  neu berechnet, 5 km: weg",n(5000,14,true),false);
    v(0); fall("Ampel: 0 km/h gilt",Tempo.kmh(),0); fall("Ampel, 700 m",n(700,1,false),false);
    v(120,2,1,0); fall("ungueltiger Wert wird nicht benutzt",Tempo.kmh(),0); v(120,1,2,0); fall("ungueltige Meldung auch nicht",Tempo.kmh(),0); v(Float.NaN); fall("NaN auch nicht",Tempo.kmh(),0); ((DSICarVehicleStatesListener)hoerer).updateDynamicVehicleInfoHighFrequent(null,1); 
    Field z=Tempo.class.getDeclaredField("zeit"); z.setAccessible(true); z.setLong(null,System.currentTimeMillis()-61000); fall("60 s kein Wert = unbekannt",Tempo.kmh(),-1); fall("  dann wieder 1000 m",n(1000,1,false),true);
    System.out.println(schlecht==0?"TempoTest: alles bestanden":"TempoTest: "+schlecht+" anders"); System.exit(schlecht);
  }
}
