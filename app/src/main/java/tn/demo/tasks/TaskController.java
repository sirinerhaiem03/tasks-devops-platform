package tn.demo.tasks;

import jakarta.validation.Valid;
import java.util.Collection;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/tasks")
public class TaskController {

    private final Map<Long, Task> store = new ConcurrentHashMap<>();
    private final AtomicLong seq = new AtomicLong();

    @GetMapping
    public Collection<Task> all() { return store.values(); }

    @GetMapping("/{id}")
    public ResponseEntity<Task> one(@PathVariable Long id) {
        Task t = store.get(id);
        return t == null ? ResponseEntity.notFound().build() : ResponseEntity.ok(t);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Task create(@Valid @RequestBody Task task) {
        Task saved = task.withId(seq.incrementAndGet());
        store.put(saved.id(), saved);
        return saved;
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) { store.remove(id); }

    @GetMapping("/ping")
    public String ping() { return "pong v2"; }

    @GetMapping("/info")
    public Map<String, String> info() {
        return Map.of("pod", System.getenv().getOrDefault("HOSTNAME", "local"), "version", "v3");
    }
}
