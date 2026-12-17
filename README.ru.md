# Native Snipping Tool · WinRust

[English](README.md) · [Скачать](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest) · [Сообщить о проблеме](https://github.com/mirsup/WinRust-Native-Snipping-Tool/issues)

**Print Screen** (PrtSc) открывает штатную панель захвата экрана Windows без запуска Проводника. В поддерживаемых версиях «Ножниц» доступны **«Действия с текстом» / извлечение текста (OCR)**. Утилита только вызывает панель, сама не снимает экран и не распознаёт текст.

**Проверено:** Windows 11 x64, WinRust 0.8.4. **Для Windows 10 требуется тестирование.** «Фрагмент и набросок», панель и доступность OCR зависят от версии Windows и приложения. Нужны .NET Framework 4.x и рабочий обработчик `ms-screenclip:`.

### Перед установкой

1. В WinRust откройте **Настройки панели → Окна и уведомления** и выключите **«Перехватывать Win+Shift+S / PrtSc»**. Это не настройка выбора области. Переключатель касается обеих комбинаций, но утилита назначает только PrtSc.
2. Нажмите Win + R, введите `ms-screenclip:` и нажмите Enter. Если панели нет, сначала восстановите или обновите приложение захвата Windows.
3. Освободите Print Screen, если клавишу использует другая программа. При проверке встроенная привязка Print Screen в параметрах Windows была отключена.

### Как это работает

Утилита на C# регистрирует одну клавишу через `RegisterHotKey` без автоповтора и вызывает `ms-screenclip:` средствами Windows. Не устанавливает обработчик всех нажатий, не читает буфер и не меняет настройки Windows. При ошибке регистрации завершает работу (код 1409 обычно означает, что клавиша занята).

## Установка — выберите один вариант

### Один файл мода (с загрузкой EXE)

Сохраните [printscreen-snip.txt](https://raw.githubusercontent.com/mirsup/WinRust-Native-Snipping-Tool/main/store/printscreen-snip.txt) в `%APPDATA%\WinRust\mods\`, затем выйдите из учётной записи Windows и войдите снова. Не перезаписывайте существующий мод. Это предложение для каталога, а не официальное одобрение WinRust.

[Команда PowerShell](store/bootstrap.ps1) запрашивает согласие перед скачиванием неподписанного **PrintScreenSnip.exe v1.0.0** из GitHub Releases. По умолчанию выбрано «Нет». SHA-256 зафиксирован в моде и проверяется перед установкой и каждым запуском. Проверенная копия работает без сети. При несовпадении файл не запускается и не заменяется. Автообновления нет. Чтобы удалить эту версию, удалите мод, завершите PrintScreenSnip в диспетчере задач и удалите `%LOCALAPPDATA%\WinRust\PrintScreenSnip\PrintScreenSnip.exe`. Хеш защищает от подмены EXE, но не от вредоносного мода или издателя.

### Офлайн-мод из ZIP

1. Скачайте **`WinRust-Native-Snipping-Tool-windows-x64.zip`** и `SHA256SUMS.txt` из [Releases](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest). Сравните `Get-FileHash .\WinRust-Native-Snipping-Tool-windows-x64.zip` с SHA-256 для ZIP. Архив *Source code* не содержит готовой программы.
2. Распакуйте ZIP, проверьте скрипты и запустите `./install.ps1` в PowerShell из распакованной папки от обычного пользователя. Права администратора и онлайн-установщик не нужны. Цифровой подписи у EXE нет.
3. Скрипт копирует `PrintScreenSnip.exe` в `%LOCALAPPDATA%\WinRust\PrintScreenSnip\`, ставит [мод автозапуска](mod/printscreen-snip.txt) в `%APPDATA%\WinRust\mods\printscreen-snip.txt` и запускает утилиту. При следующих входах её запускает `rs-launcher` из WinRust.

**Вручную:** скопируйте EXE и файл мода по указанным путям, создав папки при необходимости, затем один раз запустите EXE. Сам `.txt` не содержит, не скачивает и не компилирует программу. `-CompanionOnly` устанавливает только EXE, если модом вы управляете отдельно. `-NoStart` пропускает первый запуск.

**Удаление или обновление:** перед установкой новой версии запустите `./uninstall.ps1` из того же распакованного ZIP. Если ставили с `-CompanionOnly`, укажите его снова. Удаление одного мода отключает автозапуск, но не останавливает работающую программу. Скрипты не заменяют и не удаляют отличающиеся файлы. Файлы WinRust не меняются.

## Сборка и проверка

В Windows PowerShell на Windows x64 с .NET Framework 4.x выполните `./build.ps1`. Результат — `build/PrintScreenSnip.exe`. В Windows выполните `./scripts/package.ps1` и `./scripts/test.ps1` для проверки ZIP во временном профиле без запуска утилиты. [GitHub Actions](https://github.com/mirsup/WinRust-Native-Snipping-Tool/actions) собирает код при изменении `main` и в PR. Тег `v*` публикует ZIP, EXE и SHA-256. Автопроверки не заменяют ручную проверку в WinRust.

Независимое дополнение для [WinRust](https://github.com/Lemxy/WinRust), не официальный компонент. [Лицензия MIT](LICENSE). Другие утилиты: [Native Clipboard](https://github.com/mirsup/WinRust-Native-Clipboard) · [PWA Icons](https://github.com/mirsup/WinRust-PWA-Icons).
