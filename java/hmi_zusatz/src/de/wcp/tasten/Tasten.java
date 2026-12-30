package de.wcp.tasten;

import com.mhi2.carplay.framework.CarplayBus;
import com.mhi2.hooks.CarplayHook;
import com.mhi2.hooks.CarplayHooks;
import de.audi.app.terminalmode.keyevents.Key;
import de.audi.app.terminalmode.keyevents.KeyState;
import de.audi.app.terminalmode.keyevents.TouchEvent;
import de.audi.atip.base.IFrameworkAccess;
import de.audi.atip.hmi.modelaccess.ChoiceModelApp;
import de.audi.atip.hmi.view.Screen;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import org.dsi.ifc.carplay.DSICarplay;

/* Die acht Stationstasten oeffnen CarPlay-Apps, solange CarPlay auf dem Bildschirm ist.
 * Belegung: /mnt/persist/carplay/tasten.conf, Zeilen "1=com.apple.Maps" .. "8=...", '#' = Kommentar,
 * "ueberall=1": belegte Tasten wechseln auch aus der Audi-Oberflaeche zu CarPlay.
 * Ohne Datei, ohne Belegung, ohne CarPlay-Sitzung oder bei einem Fehler bleibt alles wie ab Werk.
 * Weg: Adresse "app:<Kennung>" ueber den Bus an das Zusatzmodul im dio_manager (0x0121), danach
 * requestUI(4); das Modul setzt die Adresse in genau diesen Aufruf ein (media_nav_hook.c). */
public final class Tasten implements CarplayHook {
    static final int CMD_REQUEST_UI_URL = 0x0121;
    static final int CARPLAY_SCREEN = 3200000;
    static final int UI_ANKER = 4;
    static final int WECHSEL_ZU_CARPLAY = 4095;
    static final long PARK_MS = 5000L;
    static final long WECHSEL_SPERRE_MS = 1000L;
    static String conf = "/mnt/persist/carplay/tasten.conf"; /* Pruefstand setzt andere Pfade */
    static String aus = "/mnt/persist/carplay/aus_tasten"; /* Auswahlmenue: Tasten bleiben bei Audi */

    private static volatile Object sitzung;
    private static volatile String geparkt;
    private static volatile long geparktUm;
    private static long letzterWechsel;

    static final class Belegung {
        final String[] app = new String[8];
        boolean ueberall;
    }

    static Belegung lade(String pfad) {
        Belegung b = new Belegung();
        BufferedReader r = null;
        try {
            File f = new File(pfad);
            if (new File(aus).exists() || !f.exists() || f.length() > 8192L) return b;
            r = new BufferedReader(new FileReader(f));
            String z;
            int zeilen = 0;
            while ((z = r.readLine()) != null && zeilen++ < 200) {
                z = z.trim();
                if (z.length() == 0 || z.charAt(0) == '#') continue;
                int g = z.indexOf('=');
                if (g < 1) continue;
                String k = z.substring(0, g).trim();
                String w = z.substring(g + 1).trim();
                if ("ueberall".equals(k)) {
                    b.ueberall = "1".equals(w);
                } else if (k.length() == 1 && k.charAt(0) >= '1' && k.charAt(0) <= '8' && gueltig(w)) {
                    b.app[k.charAt(0) - '1'] = w;
                }
            }
        } catch (Throwable t) {
            log("Belegung nicht lesbar: " + t);
            return new Belegung();
        } finally {
            if (r != null) {
                try {
                    r.close();
                } catch (Throwable t) {
                    /* nichts zu tun */
                }
            }
        }
        return b;
    }

    static boolean gueltig(String w) {
        if (w.length() < 3 || w.length() > 120) return false;
        for (int i = 0; i < w.length(); i++) {
            char c = w.charAt(i);
            if (!(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '.' || c == '-' || c == '_'))
                return false;
        }
        return true;
    }

    /* Aus PresetManager.handleExecution: true = erledigt, false = Audi-Funktion ausfuehren. */
    public static boolean taste(int index) {
        try {
            Object c = sitzung;
            if (c == null || index < 0 || index > 7) return false;
            Belegung b = lade(conf);
            String app = b.app[index];
            if (app == null) return false;
            IFrameworkAccess fw = (IFrameworkAccess) CarplayHooks.field(c, "fw");
            boolean vorn = imVordergrund(fw);
            if (!vorn && !b.ueberall) return false;
            DSICarplay dsi = (DSICarplay) CarplayHooks.field(c, "dsiCarplay");
            if (dsi == null || !sende(app)) {
                log("Taste " + (index + 1) + ": Zusatzmodul nicht verbunden");
                return vorn; /* in CarPlay nicht ungefragt zum Radio wechseln */
            }
            if (!vorn) {
                geparktUm = System.currentTimeMillis();
                geparkt = app;
            }
            dsi.requestUI(UI_ANKER);
            if (!vorn) wechsle(fw);
            log("Taste " + (index + 1) + " -> App gestartet, CarPlay vorn=" + vorn);
            return true;
        } catch (Throwable t) {
            log("Taste " + (index + 1) + ": " + t);
            return false;
        }
    }

    static String zeichen = "/tmp/wcp_hmi_bereit";
    static long takt = 2000L;

    /* Aus PresetManager.initialize: sobald zehn Sekunden lang ein Bildschirm da ist, entsteht die Datei
     * `zeichen`. Erst damit gilt der Start mit den Zusaetzen als gelungen (hmi_waechter.sh). */
    public static void oberflaeche(final IFrameworkAccess fw) {
        try {
            Thread t = new Thread(new Runnable() {
                public void run() {
                    int gut = 0;
                    for (int i = 0; i < 300 && gut < 5; i++) {
                        try {
                            Thread.sleep(takt);
                            gut = fw.getHMIService().getRootWindow(0).getCurrentScreen() != null ? gut + 1 : 0;
                        } catch (Throwable x) {
                            gut = 0;
                        }
                    }
                    if (gut < 5) return;
                    java.io.FileOutputStream o = null;
                    try {
                        o = new java.io.FileOutputStream(zeichen);
                        o.write('1');
                    } catch (Throwable x) {
                        log("Lebenszeichen: " + x);
                    } finally {
                        if (o != null) {
                            try {
                                o.close();
                            } catch (Throwable x) {
                                /* nichts zu tun */
                            }
                        }
                    }
                    klima(fw);
                }
            }, "wcp-lebenszeichen");
            t.setDaemon(true);
            t.start();
        } catch (Throwable x) {
            log("Lebenszeichen: " + x);
        }
    }

    /* Klimadaten mitlesen: nur wenn wcp_klima.jar geladen ist (Auswahlmenue), und erst nach dem Lebenszeichen. */
    static void klima(IFrameworkAccess fw) {
        try {
            Class.forName("de.wcp.klima.Klima").getMethod("start", new Class[]{IFrameworkAccess.class}).invoke(null, new Object[]{fw});
        } catch (ClassNotFoundException x) {
            /* abgewaehlt */
        } catch (Throwable x) {
            log("Klima: " + x);
        }
    }

    static boolean imVordergrund(IFrameworkAccess fw) {
        Screen s = fw.getHMIService().getRootWindow(0).getCurrentScreen();
        return s != null && s.getID() == CARPLAY_SCREEN;
    }

    static boolean sende(String app) throws Exception {
        return CarplayBus.getInstance().sendBinary(CMD_REQUEST_UI_URL, ("app:" + app).getBytes("ISO-8859-1"));
    }

    private static void wechsle(IFrameworkAccess fw) {
        long jetzt = System.currentTimeMillis();
        synchronized (Tasten.class) {
            if (jetzt >= letzterWechsel && jetzt - letzterWechsel < WECHSEL_SPERRE_MS) return;
            letzterWechsel = jetzt;
        }
        ChoiceModelApp m = fw.getHmiServiceApp().getChoiceModel(WECHSEL_ZU_CARPLAY);
        m.setValue(m.getValue() == 0 ? 1 : 0);
    }

    public int inputFeatures(Object controller, int features) {
        sitzung = controller;
        int n = 0;
        Belegung b = lade(conf);
        for (int i = 0; i < 8; i++) if (b.app[i] != null) n++;
        log("CarPlay-Sitzung beginnt, belegte Tasten: " + n);
        if (n > 0) {
            try {
                CarplayBus.getInstance().start(); /* laeuft schon, wenn Navi-Hinweise oder Cover aktiv sind */
            } catch (Throwable t) {
                log("Verbindung zum Zusatzmodul: " + t);
            }
        }
        return features;
    }

    /* Beim Wechsel zu CarPlay fragt Audi requestUI(0) an; kurz nach einem Tastendruck wird daraus die App. */
    public int requestUI(Object controller, int ui) {
        String app = geparkt;
        if (ui != 0 || app == null || sitzung != controller) return ui;
        geparkt = null;
        if (System.currentTimeMillis() - geparktUm >= PARK_MS) return ui;
        try {
            if (sende(app)) return UI_ANKER;
        } catch (Throwable t) {
            log("requestUI: " + t);
        }
        return ui;
    }

    public void stop(Object controller) {
        if (sitzung != controller) return;
        sitzung = null;
        geparkt = null;
        log("CarPlay-Sitzung beendet");
    }

    public boolean key(Object controller, Key key, KeyState state) {
        return false;
    }

    public void rotary(Object controller, int steps) {
    }

    public boolean touches(Object controller, TouchEvent[] events) {
        return false;
    }

    private static void log(String s) {
        CarplayHooks.log("Tasten " + s);
    }
}
