package tn.demo.tasks;

import jakarta.validation.constraints.NotBlank;

public record Task(Long id, @NotBlank String title, boolean done) {
    public Task withId(Long newId) { return new Task(newId, title, done); }
}
