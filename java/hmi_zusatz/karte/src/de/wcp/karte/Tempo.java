package de.wcp.karte;

import com.mhi2.carplay.rgd.HuFramework;
import com.mhi2.carplay.framework.Log;
import de.audi.atip.base.IFrameworkAccess;
import java.util.Hashtable;
import org.dsi.ifc.base.DSIBase;
import org.dsi.ifc.base.DSIListener;
import org.dsi.ifc.carvehiclestates.DSICarVehicleStatesListener;
import org.dsi.ifc.carvehiclestates.DynamicVehicleInfoHighFrequent;
import org.dsi.ifc.global.CarBCSpeed;
import org.osgi.framework.BundleContext;
import org.osgi.framework.ServiceReference;

/* Liest die Fahrzeuggeschwindigkeit mit (DSICarVehicleStates, Attribut 14), fuer Pfeil. Nur Zuhoeren.
 * Start mit der ersten Zielfuehrung. Solange noch kein Wert ueber 5 km/h kam, gilt sie als unbekannt. */
final class Tempo {
    static final String DIENST = "org.dsi.ifc.carvehiclestates.DSICarVehicleStates";
    static final int WERT = 14;
    static final long ALT = 60000L;
    static long pause = 3000L;

    private static boolean gestartet;
    private static volatile boolean gefahren;
    private static volatile int kmh = -1;
    private static volatile long zeit;

    private Tempo() {
    }

    /* km/h oder -1 = unbekannt */
    static int kmh() {
        if (!gefahren) return -1;
        long d = System.currentTimeMillis() - zeit;
        return d < 0L || d > ALT ? -1 : kmh;
    }

    static void start() {
        synchronized (Tempo.class) {
            if (gestartet) return;
            gestartet = true;
        }
        try {
            Thread t = new Thread(new Runnable() {
                public void run() {
                    verbinden();
                }
            }, "wcp-tempo");
            t.setDaemon(true);
            t.start();
        } catch (Throwable t) {
            Log.w("Kombikarte", "Tempo: " + t);
        }
    }

    static void verbinden() {
        try {
            for (int i = 0; i < 10; i++) {
                IFrameworkAccess fw = HuFramework.access();
                if (fw != null && verbinde(fw.getBundleCxt())) {
                    Log.i("Kombikarte", "Tempo: Fahrzeugdienst gefunden");
                    return;
                }
                Thread.sleep(pause);
            }
            Log.w("Kombikarte", "Tempo: Fahrzeugdienst nicht gefunden");
        } catch (Throwable t) {
            Log.w("Kombikarte", "Tempo: " + t);
        }
    }

    static boolean verbinde(BundleContext b) throws Exception {
        if (b == null) return false;
        ServiceReference[] r = b.getServiceReferences(DIENST, null);
        ServiceReference q = null;
        for (int i = 0; r != null && i < r.length; i++)
            if (new Integer(0).equals(r[i].getProperty(DSIBase.DEVICE_INSTANCE))) q = r[i];
        Object d = q == null ? null : b.getService(q);
        if (!(d instanceof DSIBase)) return false;
        Hashtable e = new Hashtable(2);
        e.put(DSIBase.DEVICE_NAME, DSICarVehicleStatesListener.class.getName());
        e.put(DSIBase.DEVICE_INSTANCE, new Integer(0));
        DSIListener h = new Hoerer();
        b.registerService(DSIListener.class.getName(), h, e);
        ((DSIBase) d).setNotification(new int[]{WERT}, h);
        return true;
    }

    static void melde(DynamicVehicleInfoHighFrequent w, int gueltig) {
        try {
            CarBCSpeed s = w == null || gueltig != 1 ? null : w.vehicleSpeed;
            if (s == null || s.speedValueState != 1) return;
            float v = s.speedUnit == 1 ? s.speedValue * 1.609F : s.speedValue;
            if (!(v >= 0F && v < 400F)) return;
            kmh = (int) v;
            zeit = System.currentTimeMillis();
            if (!gefahren && v > 5F) {
                gefahren = true;
                Log.i("Kombikarte", "Tempo: Fahrwerte kommen an, Einheit " + s.speedUnit);
            }
        } catch (Throwable t) {
            /* Mitlesen darf nie stoeren */
        }
    }
}
