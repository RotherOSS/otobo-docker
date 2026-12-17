#!/bin/bash

# Print OTOBO metrics in the Prometheus text format.

set -euo pipefail

compose_dir=$(dirname "$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")")
cd "$compose_dir"

# shortcut: assumes the database 'otobo', make it configurable if needed
# create_time is set by the database via current_timestamp, so NOW() uses the same clock.
read -r messages oldest_seconds < <(docker compose exec -T db sh -c 'mariadb -uroot -p"$MYSQL_ROOT_PASSWORD" otobo -N -e \
    "SELECT COUNT(*), COALESCE(TIMESTAMPDIFF(SECOND, MIN(create_time), NOW()), 0) FROM mail_queue"')

echo "# HELP otobo_mail_queue_messages Number of messages in the mail queue."
echo "# TYPE otobo_mail_queue_messages gauge"
echo "otobo_mail_queue_messages $messages"
echo "# HELP otobo_mail_queue_oldest_seconds Age of the oldest message in the mail queue."
echo "# TYPE otobo_mail_queue_oldest_seconds gauge"
echo "otobo_mail_queue_oldest_seconds $oldest_seconds"
# Based on the defaults: MailQueueSend runs every minute, ItemMaxAttempts 3, IncrementAttemptDelayInMinutes 2.
echo "# HELP otobo_mail_queue_oldest_seconds_threshold Suggested alert threshold for otobo_mail_queue_oldest_seconds."
echo "# TYPE otobo_mail_queue_oldest_seconds_threshold gauge"
echo 'otobo_mail_queue_oldest_seconds_threshold{severity="warning"} 300'
echo 'otobo_mail_queue_oldest_seconds_threshold{severity="critical"} 900'
