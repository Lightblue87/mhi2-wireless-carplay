import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.jar.JarFile;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;

/** Setzt an den Anfang von PresetManager.handleExecution(I)Z: if (Tasten.taste(n)) return true; */
public final class TastenPatch {
    static final String PM = "de/eso/widgets/preset/PresetManager";
    public static void main(String[] a) throws Exception {
        byte[] in;
        try (JarFile j = new JarFile(a[0]); InputStream s = j.getInputStream(j.getEntry(PM + ".class"))) { in = s.readAllBytes(); }
        StringBuilder h = new StringBuilder();
        for (byte b : MessageDigest.getInstance("SHA-256").digest(in)) h.append(String.format("%02x", b));
        if (!h.toString().equals("0bab8b52a320c24f6ff9ec79e8474be2609a5a31bfd87b3866a539ebdbce050f")) throw new Error("PresetManager unbekannt: " + h);
        ClassNode c = new ClassNode();
        new ClassReader(in).accept(c, 0);
        c.version = Opcodes.V1_4;
        int n = 0, e = 0;
        for (MethodNode m : c.methods) {
            if (m.name.equals("initialize") && m.desc.equals("()V")) {
                for (AbstractInsnNode q = m.instructions.getFirst(); q != null; q = q.getNext()) {
                    if (q.getOpcode() != Opcodes.RETURN) continue;
                    InsnList k = new InsnList();
                    k.add(new VarInsnNode(Opcodes.ALOAD, 0));
                    k.add(new FieldInsnNode(Opcodes.GETFIELD, PM, "framework", "Lde/audi/atip/base/IFrameworkAccess;"));
                    k.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "de/wcp/tasten/Tasten", "oberflaeche", "(Lde/audi/atip/base/IFrameworkAccess;)V", false));
                    m.instructions.insertBefore(q, k);
                    e++;
                }
                continue;
            }
            if (!m.name.equals("handleExecution") || !m.desc.equals("(I)Z")) continue;
            LabelNode weiter = new LabelNode();
            InsnList k = new InsnList();
            k.add(new VarInsnNode(Opcodes.ILOAD, 1));
            k.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "de/wcp/tasten/Tasten", "taste", "(I)Z", false));
            k.add(new JumpInsnNode(Opcodes.IFEQ, weiter));
            k.add(new InsnNode(Opcodes.ICONST_1));
            k.add(new InsnNode(Opcodes.IRETURN));
            k.add(weiter);
            m.instructions.insertBefore(m.instructions.getFirst(), k);
            n++;
        }
        if (n != 1) throw new Error("handleExecution " + n + "x gefunden");
        if (e != 1) throw new Error("initialize " + e + "x gefunden");
        ClassWriter w = new ClassWriter(ClassWriter.COMPUTE_MAXS);
        c.accept(w);
        Path p = Paths.get(a[1], PM + ".class");
        Files.createDirectories(p.getParent());
        Files.write(p, w.toByteArray());
    }
}
