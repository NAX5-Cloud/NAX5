# NAX5

Клиент NAX5 для удалённой игры на физической PlayStation 5.

## Alpha 0.5 Build 17 для Windows x64

[Скачать NAX5-windows.zip](https://github.com/NAX5-Cloud/NAX5/releases/download/alpha-0.5-build-17/NAX5-windows.zip) · [Что изменилось](https://github.com/NAX5-Cloud/NAX5/releases/tag/alpha-0.5-build-17) · [Все версии](https://github.com/NAX5-Cloud/NAX5/releases)

Для игры нужны Windows 10 или 11 (x64), геймпад, стабильное подключение к интернету и аккаунт [NAX5](https://www.cloudgta6.com/). Для Full HD рекомендуем 15–20 Мбит/с и подключение по кабелю или Wi-Fi 5 ГГц.

1. Зарегистрируйтесь на сайте и подтвердите почту.
2. Распакуйте ZIP и запустите `NAX5.exe`.
3. Войдите с теми же почтой и паролем, что на сайте, и нажмите «Играть».

Добавлять PS5 вручную, указывать IP, PIN или токен PSN не нужно.

### Если окно пустое или клиент закрывается при запуске

Закройте NAX5. Если окно зависло, завершите свой процесс `chiaki.exe` в диспетчере задач. В меню «Пуск» выберите **NAX5 (OpenGL)**. Этот ярлык включает OpenGL на один запуск. Чтобы оставить OpenGL, выберите его в настройках видео. В новых профилях OpenGL уже включён. Для HDR нужен Vulkan.

### Проверка загрузки

Сборка не подписана, поэтому Windows SmartScreen может показать предупреждение. Чтобы проверить файл, выполните в папке загрузки команду PowerShell `Get-FileHash .\NAX5-windows.zip -Algorithm SHA256`. Если результат отличается, не запускайте установщик.

SHA-256 архива Build 17

```text
bcd671bd48bec1df0b58e03a72df4b30c907f522afdbc4e41e18444bcf72cd24
```

## Поддержка

[Чат поддержки](https://t.me/+SIDn9T3yD5kyMjhi) · [Сообщить об ошибке](https://github.com/NAX5-Cloud/NAX5/issues) · [Известные проблемы](KNOWN-ISSUES.md)

## Исходный код и лицензия

[Исходники Build 17](https://github.com/NAX5-Cloud/NAX5/tree/alpha-0.5-build-17) основаны на [chiaki-ng](https://github.com/chiaki-ng/chiaki-ng) v1.10.0. Код распространяется по AGPL-3.0. См. [COPYING](COPYING), [LICENSES](LICENSES) и [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

[Руководство разработчика](NAX5.md) · [Поддержка форка](FORK-MAINTENANCE.md) · [Upstream](UPSTREAM.md)
