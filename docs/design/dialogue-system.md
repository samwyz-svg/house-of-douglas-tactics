# Dialogue system

- Now: prewritten lines, player picks topics and responses from a menu
  (Skyrim-style). Tool: Godot Dialogue Manager (MIT).
- Later goal: generated dialogue. Each character has guidelines (persona,
  topics, goals) and picks their own words, so every character feels unique.
- So from day one, store per-character guidelines as data. A local language
  model could generate lines later, with the written lines as fallback.
- Ties into the historical-contact profiles (traits, motives, likes, reaction
  rules, sourced) in the social system.
