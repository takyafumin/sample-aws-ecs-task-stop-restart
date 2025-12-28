# ECS Stop / Start Verification (Minimal & Executable)

ECS Service の起動 / 停止（desired count 切替）挙動を、実際に動かして確認するための最小検証環境。

- ECR 不使用
- 公式イメージ（public.ecr.aws）を直接使用
- 常駐タスク（ログ出力）
- CloudFormation で構築
- AWS CLI で検証

---

## 検証環境

- Region: ap-northeast-1
- Launch type: Fargate
- Network: Public Subnet + AssignPublicIp
- Load Balancer: なし
- Image: public.ecr.aws/docker/library/alpine:3.19
- Log: CloudWatch Logs

---

## 事前確認

```bash
aws sts get-caller-identity
aws configure list
```

正しい AWS アカウント・リージョンであることを確認する。

---

## 構築手順

### 1. Network Stack 作成

```bash
aws cloudformation deploy \
  --region ap-northeast-1 \
  --stack-name ecs-batch-test-network \
  --template-file 01-network.yml \
  --parameter-overrides NamePrefix=ecs-batch-test
```

確認:

```bash
aws cloudformation describe-stacks \
  --region ap-northeast-1 \
  --stack-name ecs-batch-test-network \
  --query "Stacks[0].StackStatus"
```

期待結果:
CREATE_COMPLETE

---

### 2. ECS Stack 作成

```bash
aws cloudformation deploy \
  --region ap-northeast-1 \
  --stack-name ecs-batch-test-ecs \
  --template-file 02-ecs.yml \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameter-overrides NamePrefix=ecs-batch-test DesiredCount=1
```

確認:

```bash
aws cloudformation describe-stacks \
  --region ap-northeast-1 \
  --stack-name ecs-batch-test-ecs \
  --query "Stacks[0].StackStatus"
```

期待結果:
CREATE_COMPLETE

---

## 実行検証

### Service 状態確認（起動直後）

```bash
aws ecs describe-services \
  --region ap-northeast-1 \
  --cluster ecs-batch-test \
  --services ecs-batch-test \
  --query "services[0].{desired:desiredCount,running:runningCount,pending:pendingCount}"
```

期待結果:
desired = 1
running = 1
pending = 0

---

### ログ確認

```bash
aws logs tail /ecs/ecs-batch-test --region ap-northeast-1 --since 1m
```

起動中は 10 秒ごとに日時ログが出続ける。

---

## 停止検証

```bash
aws ecs update-service \
  --region ap-northeast-1 \
  --cluster ecs-batch-test \
  --service ecs-batch-test \
  --desired-count 0
```

確認:

```bash
aws ecs describe-services \
  --region ap-northeast-1 \
  --cluster ecs-batch-test \
  --services ecs-batch-test \
  --query "services[0].{desired:desiredCount,running:runningCount,pending:pendingCount}"
```

期待結果:
desired = 0
running = 0
pending = 0

---

## 再起動検証

```bash
aws ecs update-service \
  --region ap-northeast-1 \
  --cluster ecs-batch-test \
  --service ecs-batch-test \
  --desired-count 1
```

新しいタスクが起動し、ログが再開する。

---

## 後片付け

```bash
aws cloudformation delete-stack --region ap-northeast-1 --stack-name ecs-batch-test-ecs
aws cloudformation delete-stack --region ap-northeast-1 --stack-name ecs-batch-test-network
```

