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
        schreib(s, a[1]);
        ClassNode g = lies(a[0], G);
        MethodNode u = m(g, "updateMapScale", "(IZIIZ)V");
        u.instructions.clear(); u.tryCatchBlocks.clear(); if (u.localVariables != null) u.localVariables.clear();
        u.instructions.add(new VarInsnNode(Opcodes.ALOAD, 0)); u.instructions.add(new FieldInsnNode(Opcodes.GETFIELD, G, "real", B));
        for (int i = 1; i <= 5; i++) u.instructions.add(new VarInsnNode(Opcodes.ILOAD, i));
        u.instructions.add(ruf("massstab", "(" + B + "IZIIZ)V")); u.instructions.add(new InsnNode(Opcodes.RETURN));
        schreib(g, a[1]);
    }
}
