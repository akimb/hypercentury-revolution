# Debug Panels

Addon para Godot 4.4 o posterior.

1. Copiá `addons/debug_panels/` a la carpeta `addons/` del juego.
2. Activalo en **Proyecto → Ajustes del proyecto → Plugins**.
3. Corré el juego: **F2** historial de inputs, **F3** stats, **F4** monitor avanzado.

Solo aparecen en builds de debug. Los glifos del historial se muestran si el juego tiene
el autoload `InputIconManager`; si no, se ve el texto.

Las teclas se cambian con `toggle_key` en cada panel (`debug_overlay.tscn`).
