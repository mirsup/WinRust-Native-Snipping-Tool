# Native Snipping Tool · WinRust

[English](README.md) · [Скачать printscreen-snip.txt](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/printscreen-snip.txt) · [Сообщить о проблеме](https://github.com/mirsup/WinRust-Native-Snipping-Tool/issues)

**Print Screen** открывает штатную панель захвата экрана Windows. «Действия с текстом» и извлечение текста (OCR) зависят от версии «Ножниц».

**Обязательно:** WinRust → Настройки панели → Окна и уведомления → **выключите «Перехватывать Win+Shift+S / PrtSc»**. Это не переключатель «PrtSc снимает выбранную область». Проверьте, что Win + R → `ms-screenclip:` открывает панель и другая программа не занимает клавишу.

## Установка одним файлом

1. Сохраните **[printscreen-snip.txt](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/printscreen-snip.txt)** в `%APPDATA%\WinRust\mods\`. Оставьте расширение `.txt`. Скачивать ZIP, вводить команды и копировать хеш не нужно.
2. Выйдите из учётной записи Windows и войдите снова. WinRust выполняет автозапуск при старте `rs-launcher`, а не в момент копирования файла. При установке из магазина команда запускалась бы сразу.
3. Проверьте предложение скачать программу, нажмите **«Да»** и подтвердите запрос Windows (UAC) для `PrintScreenSnipSetup.exe` под своей учётной записью. Неподписанный **обработчик Print Screen запускается от имени администратора**, чтобы сочетание работало и поверх окон с повышенными правами, например «Пуска» WinRust. При отказе установка отменяется.

Работа горячей клавиши проверена на Windows 11 x64 с WinRust 0.8.4. **Для Windows 10 требуется тестирование.** Нужны Windows PowerShell 5.1, .NET Framework 4.x, учётная запись администратора с включённым UAC. При захвате ввода удалённым клиентом и на защищённом экране UAC работа не гарантируется.

## Что устанавливается

[Мод](store/bootstrap.ps1) скачивает [установщик](src/HotkeySetup.cs) конкретной версии с GitHub Releases и сверяет его SHA-256 с хешем в моде **до запроса прав администратора**. Программа уже внутри установщика. Проверенная копия помещается в защищённый каталог Program Files. В Планировщике создаются видимые задания без самостоятельного триггера входа. Без SYSTEM, хранения паролей и изменения файлов WinRust.

Запуском управляет WinRust. Перед каждым запуском мод проверяет SHA-256 самой утилиты. Повторно скачивать файлы и подтверждать UAC не нужно. Если хеш не совпал, программа не запускается и не заменяется. Важно доверять источнику мода: это стороннее дополнение, а не официальный компонент WinRust.

Обработчик регистрирует только PrtSc через `RegisterHotKey`. Второе задание открывает `ms-screenclip:` по запросу **с обычными правами**. Утилита сама не делает снимков, не распознаёт текст и не читает буфер.

## Удаление и обновление

Удалите `.txt`, чтобы отключить следующие запуски. Для остановки и удаления программы и заданий скачайте **[PrintScreenSnipSetup.exe](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest/download/PrintScreenSnipSetup.exe)** из установленного релиза, нажмите правой кнопкой → **«Запуск от имени администратора»** и подтвердите удаление. Перед обновлением удалите предыдущую версию. Если использовали старый режим администратора v1.1.0, сначала выполните `./elevated.ps1 -Remove` из того ZIP. Не совмещайте варианты автозапуска.

<details><summary>Офлайн-пакет и сборка</summary>

В [ZIP](https://github.com/mirsup/WinRust-Native-Snipping-Tool/releases/latest) сохранён вариант без скачивания и повышения прав. Из распакованной папки от обычного пользователя запустите `./install.ps1`, для удаления — `./uninstall.ps1`. Такой вариант может не работать поверх повышенных окон. Он использует `mod/printscreen-snip.txt`, а не онлайн-мод из релиза.

Соберите обработчик: `./build.ps1`. В Windows PowerShell выполните `./scripts/package.ps1`, `./scripts/test.ps1`, `./scripts/store-mod.ps1` и `./scripts/test-store.ps1`. [GitHub Actions](https://github.com/mirsup/WinRust-Native-Snipping-Tool/actions) формирует `.txt` и хеши из конкретной сборки с тегом. В основной ветке `store/printscreen-snip.txt` — копия опубликованного файла. В CI подтверждения пользователя и запуск задания моделируются, UAC автоматически не подтверждается.

</details>

[MIT](LICENSE) · [Native Clipboard](https://github.com/mirsup/WinRust-Native-Clipboard) · [PWA Icons](https://github.com/mirsup/WinRust-PWA-Icons)
