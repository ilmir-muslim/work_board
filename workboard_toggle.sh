#!/bin/bash
# Переключатель WorkBoard: контейнер Django + агент CloudPub (clo run).
# Постоянная публикация создаётся один раз вручную: clo publish -n workboard http 8009
# URL онлайн-публикации пишется в public_url.txt — Django читает его для виджета ссылки/QR.

PROJECT_DIR="/home/ilmir_pc/dev_code/pet_project/work_board_dev/work_board"
CLO_BIN="$HOME/.local/bin/clo"
CLO_LOG="$HOME/.cache/workboard_cloudpub.log"
URL_FILE="$PROJECT_DIR/public_url.txt"
CLO_PATTERN="$CLO_BIN run"

cd "$PROJECT_DIR" || exit 1

notify() {
    notify-send "WorkBoard" "$1" --icon=dialog-information
}

# URL активной публикации; пусто, пока агент не подключился (статус offline)
public_url() {
    "$CLO_BIN" ls 2>/dev/null | grep '^online' | grep -oE 'https://[a-z0-9-]+\.cloudpub\.ru' | head -n1
}

if docker compose ps --status running --services | grep -qx "web"; then
    notify "🛑 Остановка сервера и туннеля..."
    docker compose stop
    pkill -f "$CLO_PATTERN"
    rm -f "$URL_FILE"
    notify "✅ Сервер остановлен, публичный доступ закрыт."
else
    notify "🚀 Запуск сервера и туннеля..."
    if ! docker compose up -d; then
        notify "❌ Не удалось запустить контейнер."
        exit 1
    fi
    if ! pgrep -f "$CLO_PATTERN" >/dev/null; then
        nohup "$CLO_BIN" run >"$CLO_LOG" 2>&1 &
    fi
    url=""
    for _ in $(seq 1 20); do
        url=$(public_url)
        [ -n "$url" ] && break
        sleep 1
    done
    if [ -n "$url" ]; then
        echo "$url" > "$URL_FILE"
        notify "✅ Готово! $url"
    else
        notify "⚠️ Публикация не вышла в online. Лог: $CLO_LOG"
    fi
fi