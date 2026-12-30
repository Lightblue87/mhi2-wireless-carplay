package de.wcp.karte;

import com.mhi2.carplay.framework.Log;
import com.mhi2.carplay.rgd.GatedCombiService;
import de.audi.atip.interapp.combi.bap.navi.CombiBAPServiceNavi;
import de.audi.tghu.navi.app.Navigation;
import de.audi.tghu.navi.app.cluster.ClusterService;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.FileReader;

/* CarPlay-Karte im Kombi: Zoom ueber die linke Lenkradwalze und Massstab.
 * Das Kombi schickt eine Drehung als BAP-Auftrag "MapScale" (Schritte), das Lenkrad zusaetzlich als
 * Tastenereignis (Tastatur 4, Geber 40). Solange die CarPlay-Karte zu sehen ist, gehen die Schritte ueber
 * /dev/shmem/altscreen_zoom an das Zusatzmodul statt an die verdeckte Audi-Karte. Kommt der BAP-Auftrag,
 * gilt nur er (er kommt nur in der Kartenansicht); sonst zaehlt das Tastenereignis.
 * Der Massstab der Audi-Karte wird ausgeblendet: das iPhone nennt keinen. */
public final class Kombikarte {
    private static final String TAG = "Kombikarte";
    static String zoomDatei = "/dev/shmem/altscreen_zoom";       /* Pruefstand setzt andere Pfade */
    static String conf = "/mnt/persist/carplay/tasten.conf";
    static long warteBap = 300L;

    private static volatile boolean sichtbar;
    private static volatile boolean bapGesehen;
    private static volatile boolean ohneBap;
    private static boolean wartet;
    private static int offen;
    private static boolean geladen;
    private static int summe;
    private static boolean umkehren;

    private static volatile int antworten;
    private static volatile int letzteSicht = -1;
    private static volatile int letzteRoute = -1;

    private static boolean bekannt;
    private static int a, c, d;
    private static boolean b, e;

    private Kombikarte() {
    }

    public static boolean aktiv() {
        return sichtbar;
    }

    /* aus ScreenModule.stockGuiding: "Audi fuehrt" gilt nur, wenn das Audi-Navi eine Route hat. Sonst haelt das
     * noch offene Pfeilfeld im Kombi nach dem Ende der CarPlay-Hinweise die Karte 5 s spaeter fuer Audis Karte. */
    public static boolean audiRoute() {
        boolean ja;
        try {
            Navigation n = Navigation.getInstance();
            ja = n != null && n.getRouteManager() != null && n.getRouteManager().getRoute() != null;
        } catch (Throwable t) {
            ja = true;                      /* unbekannt: wie bisher */
        }
        int w = ja ? 1 : 0;
        if (w != letzteRoute) {
            letzteRoute = w;
            Log.i(TAG, "Audi-Navi hat eine Route: " + ja);
        }
        return ja;
    }

    /* aus ScreenModule.markPhoneMapOnScreen */
    public static void anzeige(boolean an) {
        try {
            synchronized (Kombikarte.class) {
                if (sichtbar == an) return;
                sichtbar = an;
            }
            CombiBAPServiceNavi dienst = dienst();
            if (dienst != null) sendeMassstab(dienst);
            Log.i(TAG, "Kartenansicht CarPlay=" + an + ", Massstab " + (an ? "aus" : "wie Audi") + (dienst == null ? " (kein Dienst)" : "")
                + (an ? "" : ", Bildstrom " + (new File("/dev/shmem/altscreen_live").exists() ? "da" : "weg")));
        } catch (Throwable t) {
            Log.w(TAG, "anzeige: " + t);
        }
    }

    static CombiBAPServiceNavi dienst() {
        Navigation n = Navigation.getInstance();
        ClusterService s = n == null ? null : n.getClusterService();
        CombiBAPServiceNavi g = s == null ? null : s.getCombiBAPListenerCombiService();
        return g instanceof GatedCombiService ? ((GatedCombiService) g).unwrapped() : g;
    }

    /* aus GatedCombiService.updateMapScale: Stand der Audi-Karte merken, bei CarPlay "kein Massstab" melden */
    public static void massstab(CombiBAPServiceNavi echt, int a1, boolean b1, int c1, int d1, boolean e1) {
        synchronized (Kombikarte.class) {
            a = a1; b = b1; c = c1; d = d1; e = e1;
            bekannt = true;
        }
        sendeMassstab(echt);
    }

    private static void sendeMassstab(CombiBAPServiceNavi echt) {
        int a1, c1, d1;
        boolean b1, e1;
        synchronized (Kombikarte.class) {
            if (!sichtbar && !bekannt) return;
            if (sichtbar) {
                a1 = 15; b1 = false; c1 = 65535; d1 = 255; e1 = false;
            } else {
                a1 = a; b1 = b; c1 = c; d1 = d; e1 = e;
            }
        }
        echt.updateMapScale(a1, b1, c1, d1, e1);
    }

    /* Antwort auf einen Zoomauftrag des Kombis; wird auch bei gleichem Inhalt gesendet (SetGet offen) */
    public static void antwort() {
        try {
            CombiBAPServiceNavi dienst = dienst();
            if (dienst == null) {
                Log.w(TAG, "Zoomauftrag ohne Antwort: kein Dienst");
                return;
            }
            sendeMassstab(dienst);
            antworten++;
            if (antworten == 1 || antworten % 20 == 0) Log.i(TAG, "Zoomauftraege beantwortet: " + antworten);
        } catch (Throwable t) {
            Log.w(TAG, "antwort: " + t);
        }
    }

    /* nur fuers Protokoll: was das Kombi zur Karte meldet */
    public static void sichtbarkeit(boolean karte, boolean zusatz) {
        int w = (karte ? 1 : 0) + (zusatz ? 2 : 0);
        if (w == letzteSicht) return;
        letzteSicht = w;
        Log.i(TAG, "Kombi meldet: Karte=" + karte + " Zusatzfeld=" + zusatz);
    }

    /* aus RgdCombiBAPListener.setMapScale: true = verbraucht */
    public static boolean bapSchritte(int schritte) {
        if (!sichtbar) return false;
        if (schritte != 0) {
            bapGesehen = true;
            zoom(schritte, "BAP");
        }
        return true;
    }

    /* aus ScreenModule.onEncoder2 */
    public static void walze(int tastatur, int geber, int schritte) {
        if (tastatur != 4 || geber != 40 || schritte == 0 || !sichtbar || bapGesehen) return;
        if (ohneBap) {
            zoom(-schritte, "Walze");
            return;
        }
        synchronized (Kombikarte.class) {
            offen += schritte;
            if (wartet) return;
            wartet = true;
        }
        Thread t = new Thread(new Runnable() {
            public void run() {
                try {
                    Thread.sleep(warteBap);
                } catch (InterruptedException x) {
                    /* weiter */
                }
                int s;
                synchronized (Kombikarte.class) {
                    s = offen;
                    offen = 0;
                    wartet = false;
                }
                if (bapGesehen) return;
                ohneBap = true;
                if (s != 0) zoom(-s, "Walze");
            }
        }, "wcp-karte-walze");
        t.setDaemon(true);
        t.start();
    }

    /* Schritt > 0 verkleinert, < 0 vergroessert (so wertet das Zusatzmodul die Summe) */
    private static synchronized void zoom(int schritte, String quelle) {
        try {
            if (!geladen) {
                geladen = true;
                summe = zahl(zeile(zoomDatei, null));
                umkehren = "1".equals(zeile(conf, "zoom_umkehren"));
            }
            summe += umkehren ? -schritte : schritte;
            FileOutputStream o = new FileOutputStream(zoomDatei);
            try {
                o.write(String.valueOf(summe).getBytes());
            } finally {
                o.close();
            }
            Log.i(TAG, "Zoom " + quelle + " " + schritte + ", Summe " + summe);
        } catch (Throwable t) {
            Log.w(TAG, "Zoom: " + t);
        }
    }

    private static int zahl(String s) {
        try {
            return s == null ? 0 : Integer.parseInt(s.trim());
        } catch (NumberFormatException x) {
            return 0;
        }
    }

    /* erste Zeile, oder mit Schluessel der Wert der Zeile "schluessel=wert" */
    private static String zeile(String pfad, String schluessel) {
        BufferedReader r = null;
        try {
            File f = new File(pfad);
            if (!f.exists() || f.length() > 8192L) return null;
            r = new BufferedReader(new FileReader(f));
            String z;
            int n = 0;
            while ((z = r.readLine()) != null && n++ < 200) {
                if (schluessel == null) return z;
                z = z.trim();
                if (z.startsWith(schluessel + "=")) return z.substring(schluessel.length() + 1).trim();
            }
        } catch (Throwable t) {
            /* wie nicht vorhanden */
        } finally {
            if (r != null) try { r.close(); } catch (Throwable t) { /* egal */ }
        }
        return null;
    }
}
