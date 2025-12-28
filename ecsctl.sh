#!/usr/bin/env bash
set -e

REGION=ap-northeast-1
NAME=ecs-batch-test

case "$1" in
start)
  aws ecs update-service --region $REGION --cluster $NAME --service $NAME --desired-count 1
  ;;
stop)
  aws ecs update-service --region $REGION --cluster $NAME --service $NAME --desired-count 0
  ;;
status)
  aws ecs describe-services --region $REGION --cluster $NAME --services $NAME \
    --query "services[0].{desired:desiredCount,running:runningCount,pending:pendingCount}"
  ;;
*)
  echo "usage: $0 {start|stop|status}"
  ;;
esac
