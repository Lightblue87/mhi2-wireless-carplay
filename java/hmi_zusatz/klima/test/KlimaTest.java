package de.wcp.klima;
import java.io.*;
import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import org.dsi.ifc.caraircondition.*;
public class KlimaTest {
    static List<String> rufe = new ArrayList<>();
    static Object p(Class<?> c, InvocationHandler h) { return Proxy.newProxyInstance(KlimaTest.class.getClassLoader(), new Class[]{c}, h); }
    static String lies() throws Exception { File f = new File(Klima.datei); return f.exists() ? new String(Files.readAllBytes(f.toPath()), "ISO-8859-1") : ""; }
    static void neu(String d) throws Exception { new File(d).delete(); Klima.datei = d; for (String n : new String[]{"gestartet", "zeilen"}) { Field f = Klima.class.getDeclaredField(n); f.setAccessible(true); if (n.equals("zeilen")) f.setInt(null, 0); else f.setBoolean(null, false); } Field l = Klima.class.getDeclaredField("letzte"); l.setAccessible(true); ((Hashtable) l.get(null)).clear(); rufe.clear(); }
    static void ok(boolean b, String s) { System.out.println((b ? "ok      " : "FEHLER  ") + s); if (!b) System.exit(1); }
    public static void main(String[] a) throws Exception {
        final Object[] hoerer = new Object[1]; final boolean[] da = {true};
        final Object dienst = p(DSICarAirCondition.class, (x, m, g) -> { rufe.add(m.getName()); if (m.getName().equals("setNotification")) hoerer[0] = g[1]; return null; });
        final Object ref = p(org.osgi.framework.ServiceReference.class, (x, m, g) -> null);
        final Object bc = p(org.osgi.framework.BundleContext.class, (x, m, g) -> {
            if (m.getName().equals("getServiceReferences")) { if (!da[0]) return null; Object r = Array.newInstance(org.osgi.framework.ServiceReference.class, 1); Array.set(r, 0, ref); return r; }
            if (m.getName().equals("getService")) return dienst;
            if (m.getName().equals("registerService")) { rufe.add("registerService " + ((Hashtable) g[2]).get("DEVICE_NAME")); return null; }
            throw new Error(m.getName()); });
        de.audi.atip.base.IFrameworkAccess fw = (de.audi.atip.base.IFrameworkAccess) p(de.audi.atip.base.IFrameworkAccess.class, (x, m, g) -> { if (m.getName().equals("getBundleCxt")) return bc; throw new Error(m.getName()); });
        String d = a[0]; Klima.pause = 5; Klima.aus = d + "/aus_klima";
        neu(d + "/k1"); Klima.start(fw);
        ok(rufe.equals(Arrays.asList("registerService " + Klima.HOERER, "setNotification")), "nur anmelden und zuhoeren, keine set-Funktion: " + rufe);
        DSICarAirConditionListener h = (DSICarAirConditionListener) hoerer[0];
        h.updateAirconTempZone1(new AirconTemp(215, 1), 1); h.updateAirconTempZone1(new AirconTemp(215, 1), 1); h.updateAirconAC(true, 1); h.updateAirconSeatHeaterZone1(2, 3, 1); h.updateAirconTempZone2(null, 2);
        String s = lies(); System.out.print(s);
        ok(s.split("\n").length == 5 && s.contains("updateAirconSeatHeaterZone1: 2 | 3 | 1") && s.contains("updateAirconTempZone2: null | 2"), "Aenderungen einmal, Wiederholung nicht");
        int n = 0; for (Method m : DSICarAirConditionListener.class.getMethods()) { Class<?>[] t = m.getParameterTypes(); Object[] g = new Object[t.length]; for (int i = 0; i < t.length; i++) g[i] = t[i] == int.class ? (Object) 7 : t[i] == boolean.class ? (Object) true : null; m.invoke(h, g); n++; }
        ok(true, n + " Meldungen alle ohne Fehler");
        for (int i = 0; i < 2000; i++) h.updateAirconPopupTime(i, 1);
        ok(lies().split("\n").length == Klima.MAX_ZEILEN + 1, "Groesse begrenzt: " + lies().length() + " Byte");
        neu(d + "/k2"); Klima.start(fw); Klima.start(fw); ok(rufe.size() == 2, "zweiter Start ohne Wirkung");
        neu(d + "/k3"); da[0] = false; Klima.start(fw); ok(lies().contains("nicht gefunden") && rufe.isEmpty(), "Dienst fehlt");
        neu(d + "/k4"); da[0] = true; new File(Klima.aus).createNewFile(); Klima.start(fw); ok(rufe.isEmpty() && lies().isEmpty(), "abgewaehlt"); new File(Klima.aus).delete();
        neu("/gibt/es/nicht/x"); Klima.start(fw); ((DSICarAirConditionListener) hoerer[0]).updateAirconAC(false, 1); ok(true, "nicht schreibbar");
        neu(d + "/k5"); Klima.start(null); ok(lies().contains("Fehler"), "Fehler wird abgefangen");
        System.out.println("KlimaTest: alles bestanden");
    }
}
