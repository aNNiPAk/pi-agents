# Проверка Pi через OpenCode Go, 15.12.2026

Два прогона, 4 и 5 запросов. Реальные PiAgent из out, SessionDatabase, Pi CLI, OpenCode Go. Тест подставляет окружение чата, состояние ходов и пустые службы инструментов. Проверяет выбор и восстановление модели, без проверки восстановления истории интерфейса и правок.

Во втором прогоне A прошёл DeepSeek V4.1 Flash low → high → Qwen 3.8 Flash high, B остался на DeepSeek low. Некорректный уровень отвергнут, выбор не изменился. После закрытия обеих баз и пересоздания провайдера getChatMetadata вернул обе пары. Повторный запрос A вернул SKY417. Отдельный JSONL B содержит RIVER62. Проверены события thinking_level_change и модель ответов в JSONL.

Для повтора скопировать picker-check.mjs рядом с каталогом editor в D:/Temp/pi-vscode-stage3. Из editor выполнить в PowerShell с Node 24 и настроенной подпиской OpenCode Go. Расходуется квота на пять запросов.

    node ../picker-check.mjs (Get-Command pi.exe).Source

## Отдельная проверка в Code OSS Dev

В боковом чате picker-ui без входа в GitHub выбран Pi. Через штатное меню отправлены три запроса в одной сессии. DeepSeek V4.1 Flash High → DeepSeek Low → GLM-5.3-Flash High. Все три ответа UI729, в двух последних запросах код отсутствовал. Подтверждено по GUI и JSONL Pi в D:/Temp/pi-vscode-stage3/check-KEMpx4/gui-sessions. Первый вызов после ENOTFOUND opencode.ai автоматически повторился успешно. Полный перезапуск окна с восстановлением выбора не проверялся.
