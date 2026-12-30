import java.io.*;
import java.nio.file.*;
import java.util.jar.JarFile;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;

/** Haengt Kombikarte an ScreenModule und GatedCombiService aus rgd_hook.jar an. Aufruf: KartePatch rgd_hook.jar Zielordner */
public final class KartePatch {
    static final String K = "de/wcp/karte/Kombikarte", S = "com/mhi2/carplay/rgd/ScreenModule", G = "com/mhi2/carplay/rgd/GatedCombiService",
        B = "Lde/audi/atip/interapp/combi/bap/navi/CombiBAPServiceNavi;";
    static ClassNode lies(String jar, String n) throws Exception {
        try (JarFile j = new JarFile(jar); InputStream s = j.getInputStream(j.getEntry(n + ".class"))) {
            ClassNode c = new ClassNode(); new ClassReader(s.readAllBytes()).accept(c, 0); return c;
        }
    }
    static void schreib(ClassNode c, String ziel) throws Exception {
        ClassWriter w = new ClassWriter(ClassWriter.COMPUTE_MAXS); c.accept(w);
        Path p = Paths.get(ziel, c.name + ".class"); Files.createDirectories(p.getParent()); Files.write(p, w.toByteArray());
    }
    static MethodNode m(ClassNode c, String n, String d) {
        MethodNode r = null;
        for (MethodNode x : c.methods) if (x.name.equals(n) && x.desc.equals(d)) { if (r != null) throw new Error("doppelt " + n); r = x; }
        if (r == null) throw new Error("fehlt: " + n + d);
        return r;
    }
    static void leer(MethodNode x) { x.instructions.clear(); x.tryCatchBlocks.clear(); if (x.localVariables != null) x.localVariables.clear(); }
    static MethodInsnNode ruf(String n, String d) { return new MethodInsnNode(Opcodes.INVOKESTATIC, K, n, d, false); }
    public static void main(String[] a) throws Exception {
        ClassNode s = lies(a[0], S);
        InsnList k = new InsnList();
        k.add(new VarInsnNode(Opcodes.ILOAD, 0)); k.add(new VarInsnNode(Opcodes.ILOAD, 1)); k.add(new VarInsnNode(Opcodes.ILOAD, 2)); k.add(ruf("walze", "(III)V"));
        m(s, "onEncoder2", "(IIIII)V").instructions.insert(k);
        k = new InsnList(); k.add(new VarInsnNode(Opcodes.ILOAD, 0)); k.add(ruf("anzeige", "(Z)V"));
        m(s, "markPhoneMapOnScreen", "(Z)V").instructions.insert(k);
        MethodNode z = m(s, "onRollerZoom", "(I)V");    /* zaehlte den Zoom der Audi-Karte; ersetzt durch Kombikarte */
        z.instructions.clear(); z.tryCatchBlocks.clear(); if (z.localVariables != null) z.localVariables.clear(); z.instructions.add(new InsnNode(Opcodes.RETURN));
        LabelNode weiter = new LabelNode();             /* stockGuiding: ohne Audi-Route immer falsch */
        k = new InsnList(); k.add(ruf("audiRoute", "()Z")); k.add(new JumpInsnNode(Opcodes.IFNE, weiter));
        k.add(new InsnNode(Opcodes.ICONST_0)); k.add(new InsnNode(Opcodes.IRETURN)); k.add(weiter);
        m(s, "stockGuiding", "()Z").instructions.insert(k);
        schreib(s, a[1]);
        ClassNode g = lies(a[0], G);
        MethodNode u = m(g, "updateMapScale", "(IZIIZ)V");
        u.instructions.clear(); u.tryCatchBlocks.clear(); if (u.localVariables != null) u.localVariables.clear();
        u.instructions.add(new VarInsnNode(Opcodes.ALOAD, 0)); u.instructions.add(new FieldInsnNode(Opcodes.GETFIELD, G, "real", B));
        for (int i = 1; i <= 5; i++) u.instructions.add(new VarInsnNode(Opcodes.ILOAD, i));
        u.instructions.add(ruf("massstab", "(" + B + "IZIIZ)V")); u.instructions.add(new InsnNode(Opcodes.RETURN));
        schreib(g, a[1]);
        ClassNode b = lies(a[0], "com/mhi2/carplay/rgd/BAPBridge");
        String st = "Lcom/mhi2/carplay/rgd/RouteGuidance$State;";
        MethodNode x = m(b, "nextManeuverIndex", "(" + st + ")I");    /* nur der erste Eintrag gilt */
        leer(x); x.instructions.add(new VarInsnNode(Opcodes.ALOAD, 0));
        x.instructions.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "de/wcp/karte/Pfeil", "naechster", "(" + st + ")I", false)); x.instructions.add(new InsnNode(Opcodes.IRETURN));
        x = m(b, "keepTurnSteady", "(" + st + "I)I");                 /* gefahrene Abbiegung nicht 8 s weiter zeigen */
        leer(x); x.instructions.add(new VarInsnNode(Opcodes.ILOAD, 2)); x.instructions.add(new InsnNode(Opcodes.IRETURN));
        /* update(): "nah = Ankunft oder Entfernung <= 1500/3000 m, sonst alter Stand" kommt jetzt aus Pfeil.nah. Muster:
         * IF_ICMPGT F; GOTO T; aload0; getfield inApproachZone; IFEQ F; T: iconst_1; GOTO E; F: iconst_0; E: istore */
        int treffer = 0;
        MethodNode u2 = m(b, "update", "(" + st + ")Z");
        for (AbstractInsnNode q = u2.instructions.getFirst(); q != null; q = q.getNext()) {
            if (q.getOpcode() != Opcodes.IF_ICMPGT) continue;
            AbstractInsnNode[] f = new AbstractInsnNode[8]; AbstractInsnNode r = q;
            for (int i = 0; i < 8; i++) { do r = r.getNext(); while (r != null && r.getOpcode() < 0); f[i] = r; if (r == null) break; }
            if (f[7] == null || f[0].getOpcode() != Opcodes.GOTO || f[2].getOpcode() != Opcodes.GETFIELD || !((FieldInsnNode) f[2]).name.equals("inApproachZone")
                || f[3].getOpcode() != Opcodes.IFEQ || f[4].getOpcode() != Opcodes.ICONST_1 || f[6].getOpcode() != Opcodes.ICONST_0 || f[7].getOpcode() != Opcodes.ISTORE) continue;
            int entf = ((VarInsnNode) q.getPrevious().getPrevious()).var, stelle = -1, typ = -1;
            for (AbstractInsnNode w = u2.instructions.getFirst(); w != q; w = w.getNext()) {
                if (!(w instanceof MethodInsnNode)) continue;
                String n = ((MethodInsnNode) w).name;
                if (n.equals("keepArrivalHonest")) stelle = ((VarInsnNode) w.getNext()).var;
                if (n.equals("isValidType") && typ < 0) typ = ((VarInsnNode) w.getPrevious()).var;
            }
            if (stelle < 0 || typ < 0) throw new Error("Variablen in update nicht gefunden");
            k = new InsnList(); k.add(new InsnNode(Opcodes.POP)); k.add(new VarInsnNode(Opcodes.ALOAD, 1));
            for (int i : new int[]{stelle, entf, typ}) k.add(new VarInsnNode(Opcodes.ILOAD, i));
            k.add(new VarInsnNode(Opcodes.ALOAD, 0)); k.add(new FieldInsnNode(Opcodes.GETFIELD, "com/mhi2/carplay/rgd/BAPBridge", "inApproachZone", "Z"));
            k.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "de/wcp/karte/Pfeil", "nah", "(" + st + "IIIZ)Z", false));
            u2.instructions.insertBefore(f[7], k); treffer++;
        }
        if (treffer != 1) throw new Error("Muster in update " + treffer + "x gefunden");
        schreib(b, a[1]);
    }
}
