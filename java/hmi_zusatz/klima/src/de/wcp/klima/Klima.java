package de.wcp.klima;

import de.audi.atip.base.IFrameworkAccess;
import java.io.File;
import java.io.FileOutputStream;
import java.util.Hashtable;
import org.dsi.ifc.base.DSIBase;
import org.dsi.ifc.base.DSIListener;
import org.osgi.framework.BundleContext;
import org.osgi.framework.ServiceReference;

/* Liest mit, welche Klimadaten das MMI vom Auto bekommt, und schreibt sie nach /tmp/wcp_klima.log.
 * Nur Zuhoeren: Hier wird keine einzige set-Funktion der Klimaanlage aufgerufen. Start aus
 * Tasten.oberflaeche, erst nachdem die Oberflaeche nachweislich laeuft. Die Klasse KlimaHoerer erzeugt
 * KlimaBau.java beim Bauen; sie reicht jede Meldung an melde() weiter. */
public final class Klima {
    static final String DIENST = "org.dsi.ifc.caraircondition.DSICarAirCondition";
    static final String HOERER = "org.dsi.ifc.caraircondition.DSICarAirConditionListener";
    /* 92/93 = was dieses Auto kann (Master, Reihe 1). Danach AC, MaxAC, EcoAC, Sync, Umluft, Zuheizer, Sonne,
     * Lenkradheizung, Scheiben, System an/aus, je Seite Temperatur, Geblaese, Verteilung, Sitzheizung, -lueftung. */
    static final int[] WERTE = {92, 93, 152, 15, 82, 83, 21, 3, 4, 5, 10, 14, 17, 19, 12, 13, 81, 7,
                                24, 30, 25, 31, 26, 32, 167, 169, 168, 170};
    static String datei = "/tmp/wcp_klima.log";
    static String aus = "/mnt/persist/carplay/aus_klima";
    static final int MAX_ZEILEN = 400;
    static final int MAX_LAENGE = 900;

    private static final Hashtable letzte = new Hashtable();
    private static int zeilen;
    private static long beginn;
    private static boolean gestartet;

    private Klima() {
    }

    public static void start(IFrameworkAccess fw) {
        synchronized (Klima.class) {
            if (gestartet || new File(aus).exists()) return;
            gestartet = true;
            beginn = System.currentTimeMillis();
        }
        for (int i = 0; i < 10; i++) {
            try {
                if (verbinde(fw)) return;
                Thread.sleep(pause);
            } catch (Throwable t) {
                schreibe("Fehler: " + t);
                return;
            }
        }
        schreibe("Klimadienst nicht gefunden");
    }

    static long pause = 3000L;

    private static boolean verbinde(IFrameworkAccess fw) throws Exception {
        BundleContext b = fw.getBundleCxt();
        ServiceReference[] r = b.getServiceReferences(DIENST, null);
        if (r == null || r.length == 0) return false;
        Object d = b.getService(r[0]);
        if (!(d instanceof DSIBase)) return false;
        DSIListener h = (DSIListener) Class.forName("de.wcp.klima.KlimaHoerer").newInstance();
        Hashtable e = new Hashtable(2);
        e.put("DEVICE_NAME", HOERER);
        e.put("DEVICE_INSTANCE", new Integer(0));
        schreibe("Klimadienst gefunden, hoere zu (nur lesen)");
        b.registerService(DSIListener.class.getName(), h, e);
        ((DSIBase) d).setNotification(WERTE, h);
        return true;
    }

    /* Aus KlimaHoerer: name = Meldung, werte = ihre Angaben, die letzte ist meist die Gueltigkeit (1 = gueltig). */
    public static void melde(String name, Object[] werte) {
        try {
            StringBuffer s = new StringBuffer();
            for (int i = 0; i < werte.length; i++) {
                if (i > 0) s.append(" | ");
                Object w = werte[i];
                s.append(w != null && w.getClass().isArray() ? "Liste" : String.valueOf(w));
            }
            String t = s.toString().replace('\n', ' ');
            if (t.length() > MAX_LAENGE) t = t.substring(0, MAX_LAENGE) + "...";
            synchronized (letzte) {
                if (t.equals(letzte.get(name))) return;
                letzte.put(name, t);
            }
            schreibe(name + ": " + t);
        } catch (Throwable t) {
            /* Mitlesen darf die Oberflaeche nie stoeren */
        }
    }

    private static synchronized void schreibe(String s) {
        if (zeilen > MAX_ZEILEN) return;
        zeilen++;
        if (zeilen > MAX_ZEILEN) s = "Grenze erreicht, weitere Aenderungen werden nicht geschrieben";
        FileOutputStream o = null;
        try {
            o = new FileOutputStream(datei, zeilen > 1);
            o.write(("+" + (System.currentTimeMillis() - beginn) / 1000L + "s " + s + "\n").getBytes("ISO-8859-1"));
        } catch (Throwable t) {
            zeilen = MAX_ZEILEN + 1;
        } finally {
            if (o != null) {
                try {
                    o.close();
                } catch (Throwable t) {
                    /* nichts zu tun */
                }
            }
        }
    }
}
