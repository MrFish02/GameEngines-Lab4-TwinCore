# Как повторить проверки

Из каталога, где находится project.godot (Godot 4.8):

```powershell
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/duo_rules.gd
godot --headless --fixed-fps 60 --path . --script res://tests/duo_scene.gd
```

duo_rules — модель/границы/баланс. duo_scene — реальная Main.tscn, маршрутизация двух вводов, кнопки, сохранение, повтор. Доступны два вида раскладки. Тестовые профили изолированы. Локальный физический rollover клавиатуры и десять пальцев двух настоящих людей не заменяются программной генерацией событий; проверьте это на той клавиатуре, которую будете показывать на защите.
