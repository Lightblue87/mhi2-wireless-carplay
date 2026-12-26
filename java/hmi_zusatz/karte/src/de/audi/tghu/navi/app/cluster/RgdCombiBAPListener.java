package de.audi.tghu.navi.app.cluster;

import com.mhi2.carplay.rgd.ScreenModule;
import de.audi.atip.log.LogChannel;
import de.audi.atip.mmicombi.IViewSizeManager;
import de.audi.tghu.command.ICommandListFactory;
import de.audi.tghu.navi.app.NavigationEnv;
import de.audi.tghu.navi.app.OperationManager;
import de.audi.tghu.navi.app.SpeechManager;
import de.audi.tghu.navi.app.audio.AudioStateMachine;
import de.audi.tghu.navi.app.map.MapManager;
import de.wcp.karte.Kombikarte;

/* Wie in rgd_hook.jar, ergaenzt um den Zoom (setMapScale, setMapScaleSetting). */
public final class RgdCombiBAPListener extends CombiBAPListener {
    public RgdCombiBAPListener(ClusterService s, LogChannel l, NavigationEnv n, SpeechManager p, OperationManager o,
                               AudioStateMachine a, MapManager m, ICommandListFactory c, IViewSizeManager v) {
        super(s, l, n, p, o, a, m, c, v);
    }

    protected void updateMapVisibility() {
        try {
            ScreenModule.onVcTileVisible(this.supplementaryMapViewVisible);
        } catch (Throwable t) {
            /* wie Vorlage */
        }
        super.updateMapVisibility();
    }

    public void setMapPresentation(boolean gross, boolean links, boolean rechts) {
        try {
            ScreenModule.onVcStage(gross);
        } catch (Throwable t) {
            /* wie Vorlage */
        }
        super.setMapPresentation(gross, links, rechts);
    }

    public void setMapScale(int schritte) {
        if (Kombikarte.bapSchritte(schritte)) {
            /* Der BAP-Auftrag braucht immer eine Antwort. updateMapScale() der Vorlage schweigt, solange die
             * Audi-Karte keinen Massstab liefert; das Kombi wiederholt dann fuenfmal und haelt die Navigation
             * danach fuer nicht verfuegbar. */
            Kombikarte.antwort();
            return;
        }
        super.setMapScale(schritte);
    }

    public void setMapVisibility(boolean karte, boolean zusatz, boolean schon) {
        Kombikarte.sichtbarkeit(karte, zusatz);
        super.setMapVisibility(karte, zusatz, schon);
    }

    public void setMapScaleSetting(int wert) {
        if (Kombikarte.aktiv()) return; /* betrifft die verdeckte Audi-Karte */
        super.setMapScaleSetting(wert);
    }
}
