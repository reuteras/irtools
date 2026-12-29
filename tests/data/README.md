# Test data

Cobalt Strike `.bin` logs are serialized Java maps. The values in these files are made up. To recreate the files, save the code below as `Generate.java` and run `java Generate.java tests/data`.

```java
import java.io.FileOutputStream;
import java.io.ObjectOutputStream;
import java.util.LinkedHashMap;
import java.util.Map;

class Generate {
    static Map<String, String> entry(String... pairs) {
        Map<String, String> map = new LinkedHashMap<>();
        for (int i = 0; i < pairs.length; i += 2) {
            map.put(pairs[i], pairs[i + 1]);
        }
        return map;
    }

    @SafeVarargs
    static void write(String file, Map<String, String>... entries) throws Exception {
        Map<String, Object> data = new LinkedHashMap<>();
        for (int i = 0; i < entries.length; i++) {
            data.put("entry" + i, entries[i]);
        }
        try (ObjectOutputStream out = new ObjectOutputStream(new FileOutputStream(file))) {
            out.writeObject(data);
        }
    }

    public static void main(String[] args) throws Exception {
        write(args[0] + "/c2info.bin",
            entry("bid", "1", "domains", "a.example"),
            entry("bid", "2", "domains", "b.example"));
        // Only the second beacon has a session
        write(args[0] + "/sessions.bin", entry("id", "2", "opened", "1700000000000"));
        write(args[0] + "/credentials.bin",
            entry("user", "alice", "password", "example-value", "realm", "EXAMPLE"));
    }
}
```
