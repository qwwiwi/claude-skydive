# claude-skydive

Как дать Claude Code управлять Skydive – агентом OpenAI, который сам работает с экраном Mac.

Claude Code ставит Skydive задачу одной командой и получает ответ в JSON. Skydive открывает Chrome, входит в кабинеты через Google, читает то, что видно только в интерфейсе, и останавливается на оплате или 2FA, если так написано в задаче.

## Что такое Skydive

Приложение из ChatGPT для Mac (macOS 26 и новее): видит экран и управляет компьютером голосом или текстом. Запуск из ChatGPT или по Control+Space. Официальное описание: https://help.openai.com/en/articles/20001745-using-skydive-on-your-mac

API, URL-схемы, AppleScript и Shortcuts у Skydive нет.

## Почему не работает «вставить текст и нажать Enter»

Мы проверили на Mac mini (macOS 27.2.1, Skydive 26.1217):
- текст в поле Skydive вставляется, но Enter из AppleScript (`key code 36`), Cmd+Enter и `cliclick kp:return` задачу не отправляют;
- Enter, отправленный в общую очередь событий через CGEvent, тоже не срабатывает;
- текст, записанный в поле через Accessibility, Skydive не принимает;
- живое нажатие Enter на клавиатуре – срабатывает.

Рабочий путь нашёлся в открытом инструменте [PallavAg/skydive-mac-cli](https://github.com/PallavAg/skydive-mac-cli) (MIT). Он фокусирует поле через Accessibility, шлёт текст и Return прямо процессу Skydive (`CGEvent.postToPid`), просит Skydive записать результат в заголовок задачи и читает его из базы Skydive только на чтение.

## Установка

Нужны: Mac с ChatGPT и включённым Skydive, Xcode Command Line Tools, право Accessibility для терминала, из которого работает Claude Code.

```sh
git clone https://github.com/qwwiwi/claude-skydive
cd claude-skydive
scripts/install.sh   # собирает skydive-mac-cli из исходников и кладёт его и обёртку sky в ~/.local/bin
sky --check          # должно быть "ready": true
```

`install.sh` не скачивает готовый бинарник: он клонирует исходники на зафиксированном коммите, показывает строки кода, которые могли бы ходить в сеть или запускать процессы (на этом коммите – только ссылка на справку), и собирает локально. Это быстрый просмотр, а не аудит.

Скилл для Claude Code – `skills/skydive/SKILL.md`. Скопируйте папку в `~/.claude/skills/` или в `.claude/skills/` проекта.

## Как ставить задачу

```sh
sky "Look at the screen without clicking or typing anything and answer in one short line: which app window is frontmost?"
```

Ответ (реальный, наш первый прогон):

```json
{"answer":"Zoom Workplace","elapsed_ms":5592,"mode":"title","ok":true,"submitted":true}
```

Что писать в задаче:
- по-английски, одна цель, точный адрес и формат ответа;
- что нельзя делать: покупать, пополнять, менять настройки, создавать ключи;
- когда остановиться: капча, код 2FA, форма оплаты;
- каким аккаунтом входить, если нужен вход через Google.

## Ответы и ошибки

| Поле `kind` | Что значит | Что делать |
|---|---|---|
| нет, `ok: true` | ответ в `answer` | использовать как прочитанное Skydive |
| `busy` | Skydive уже выполняет задачу | `sky` сам ждёт и повторяет каждые 15 с, до 12 раз |
| `draft` | в поле остался текст | очистить поле Skydive и повторить `--check` |
| `blocked` | Skydive остановился по правилу из задачи | прочитать причину, оплату и 2FA делает человек |

## Что мы получили на первом прогоне

Пять кабинетов поставщиков данных: четыре баланса прочитаны за 13–37 секунд каждый, на пятом Skydive остановился сам – появилась форма оплаты, как и требовала задача. Задача на кабинет выглядит так:

```sh
sky "In Google Chrome open https://console.groq.com/settings/billing and find the current usage cost. Read only: do not buy, top up or change settings. If a payment form or 2FA appears, stop and say so. Answer in one line."
```

## Ограничения

- Skydive тратит квоту плана ChatGPT. Остаток CLI не показывает – смотрите в настройках Skydive.
- Пока Skydive работает, мышь и экран заняты им.
- Задачи выполняются по одной.
- Инструмент неофициальный: обновление Skydive может его сломать. Коммит зафиксирован в `install.sh`, обновляйте осознанно.
- Доступ Accessibility получает всё приложение, из которого запускается CLI.
- Ответ Skydive сохраняется в заголовке задачи в его истории – не просите его читать пароли и ключи.
- «Остановись на оплате» – это инструкция агенту, а не техническая защита. Не давайте Skydive задачи там, где ошибка стоит денег.

## Благодарности

[PallavAg/skydive-mac-cli](https://github.com/PallavAg/skydive-mac-cli) – весь механизм отправки и чтения ответа. Этот репозиторий – инструкция и обёртка для Claude Code.

Лицензия MIT.
