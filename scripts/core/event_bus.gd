extends Node
## Autoload. Global signal bus so systems communicate without direct references.

## Emitted by InputDevice when the last-used input device changes (keyboard/mouse vs controller).
signal input_device_changed(device: int)
