# OneVel deployment operations

The production Compose stack contains Nginx, Rails/Puma and one PostgreSQL 17 service. Solid Cache, Solid Queue and Solid Cable remain enabled and use their own databases on that PostgreSQL instance. Solid Queue runs through the configured Puma plugin; no Redis or extra database container is needed.

## Local validation

Use the isolated Compose project and do not operate the developer project:

```sh
docker compose --project-name onevel-deploy --file compose.production.yml --env-file .env.production.example config
```

Compose scopes named volumes and its network by project. The database port is not published. Use HTTP `8080` and HTTPS `8443` for local tests, and `80`/`443` on EC2. Avoid `down -v`, `docker volume prune` and `docker system prune`.

## Secrets and production environment

On EC2, copy `.env.production.example` to `.env.production`, set permissions to `600`, then fill in the values without printing them. Keep `.env.production`, private keys and database dumps out of Git. The current application code does not read Rails Credentials; do not copy the developer's ignored `config/master.key`. If encrypted credentials become necessary, create a production-only credentials key and encrypted file via an approved secret-management process.

Generate `SECRET_KEY_BASE` once with `bin/rails secret`, store it only in `.env.production`, and preserve it across deploys. The password in `DATABASE_URL` must be URL-encoded and match `POSTGRES_PASSWORD`. `APP_HOST` is the domain without a scheme. Set distinct private image and backup buckets in `ap-northeast-1`. The app uses the EC2 instance role, not static AWS keys.

Scope image access to the image bucket's object ARN for `s3:GetObject`, `s3:PutObject` and `s3:DeleteObject`. For the backup bucket, grant the EC2 role only `s3:PutObject`, `s3:AbortMultipartUpload` and `s3:ListMultipartUploadParts` on `arn:aws:s3:::<backup-bucket>/onevel/*`. If the AWS CLI multipart uploader requires listing multipart uploads, grant `s3:ListBucketMultipartUploads` on the bucket ARN with an `s3:prefix` condition limited to `onevel/*`. Do not grant `s3:GetObject`, `s3:GetObjectVersion`, `s3:DeleteObject`, `s3:DeleteObjectVersion`, `s3:BypassGovernanceRetention`, `s3:PutObjectRetention`, `s3:PutLifecycleConfiguration`, version listing, or any bucket configuration/admin action to the EC2 role. Block public access on both buckets. Rails does not need the backup bucket name in its container environment.

The EC2 host backup process and Rails still share the same instance role. Removing backup reads means Rails cannot read stored dumps, but a compromised Rails process can still upload arbitrary data under `onevel/*`, consume storage, or interfere with future backup objects. Unique UTC timestamp/database keys, Governance retention, restrictive bucket policies and no delete/bypass/configuration permissions limit but do not eliminate this residual write risk. The subnet firewall only narrows which container can obtain the shared role; it does not distinguish host backup commands from Rails using that role. A separate backup host/service or credential broker is a future isolation improvement, not part of this MVP.

Human recovery access is separate from the EC2 role. The ordinary operator recovery role should have `s3:ListBucketVersions` limited to the backup bucket and `s3:GetObjectVersion` limited to `onevel/*`; it needs no delete or Governance bypass rights. Reserve `s3:BypassGovernanceRetention`, `s3:PutObjectRetention` and `s3:DeleteObjectVersion` for a separate, MFA-protected break-glass role with approval and CloudTrail review.

## Backup bucket retention and AWS Budget

When creating the backup bucket, enable versioning and S3 Object Lock, and set a default **Governance** retention of 30 days. Object Lock cannot be disabled later and versioning cannot be suspended on an Object Lock bucket. Apply these Lifecycle rules only to prefix `onevel/`:

1. Current-version expiration at day 35. In a versioned bucket this creates a delete marker; it does not permanently delete that current version.
2. Noncurrent-version expiration 7 days after a version becomes noncurrent. This is at least 42 days after a fresh current backup if it became noncurrent due to the day-35 expiration. Object Lock prevents Lifecycle from deleting the version before its 30-day Governance retention ends. If a version is overwritten earlier, its noncurrent timer still cannot override the remaining Object Lock retention.
3. Expired-object-delete-marker cleanup in a separate rule. S3 removes a marker only after no retained object versions remain.
4. Abort incomplete multipart uploads after 7 days.

Lifecycle actions run asynchronously and are not an exact deletion deadline. The 35-day current expiration and 7-day noncurrent delay provide margin past the 30-day retention; validate this behavior with test objects after AWS setup. Do not add a rule that expires all versions or delete markers regardless of retained versions. Lifecycle rules can apply to existing objects as soon as installed.

For normal recovery, use the human recovery role to list versions under `onevel/`, select the required key and VersionId, download that version to a private local directory, calculate SHA-256, then securely transfer the dump and checksum to EC2. Restore with the script below; it does not use AWS credentials. For emergency early removal, use the separately controlled break-glass role to explicitly bypass Governance for the required version, record approval and review CloudTrail. The EC2 instance role must never have bypass rights. To retire the bucket normally, wait until retention has elapsed, list every version and delete marker, remove all versions under the approved operator role, then delete the empty bucket. Do not suspend versioning or remove Object Lock as a shortcut.

Create a monthly AWS Cost Budget for **USD $60** with email notifications at actual cost 50% ($30), 80% ($48), 100% ($60), and forecasted cost 100%. Budgets reporting is delayed and the budget is an alert, not a hard cap: it does not stop or suspend billable resources when a threshold is crossed. Check Cost Explorer and active resources when alerts arrive.

The Rails container's AWS SDK uses the EC2 instance profile credential provider through IMDSv2; no AWS key variables are required in Compose. Require IMDSv2 (`HttpTokens=required`), keep the IPv6 metadata endpoint disabled, and use response hop limit `2` for the Docker bridge. Compose now puts Rails/Nginx on an internal frontend network, Rails/PostgreSQL on an internal database network, Rails alone on an egress network with fixed IP `172.30.240.10`, and Certbot on a separate egress network. These networks use `172.30.240.0/21`; confirm that range does not overlap the VPC, host routes, or existing Docker networks before deployment. If it does, change all four Compose subnets, the Rails IP and the matching nftables rule together.

Install the included persistent host `nftables` forward-chain rule before Docker starts. It allows forwarded traffic to `169.254.169.254` only from the fixed Rails egress IP and drops all other container sources; it also drops the IPv6 metadata address. Host-originated AWS CLI traffic is not forwarded and remains available. The included Docker systemd drop-in requires the firewall unit before Docker can start, and the firewall uses a separate nftables table rather than Docker-managed chains.

On a fresh Amazon Linux 2023 host, install the rules before the first production `docker compose up`:

```sh
sudo dnf install -y nftables
sudo install -D -m 600 deploy/nftables/onevel-imds.nft /etc/onevel/onevel-imds.nft
sudo install -D -m 750 deploy/scripts/onevel-imds-firewall /usr/local/sbin/onevel-imds-firewall
sudo install -D -m 644 deploy/systemd/onevel-imds-firewall.service /etc/systemd/system/onevel-imds-firewall.service
sudo install -D -m 644 deploy/systemd/docker.service.d/onevel-imds.conf /etc/systemd/system/docker.service.d/onevel-imds.conf
sudo systemctl daemon-reload
sudo systemctl enable --now onevel-imds-firewall.service
sudo nft list table inet onevel_imds
sudo systemctl restart docker
sudo nft list table inet onevel_imds
```

Verify the host can obtain an IMDSv2 token without printing it, Rails returns HTTP `200` from the role-name metadata endpoint, and Nginx/PostgreSQL/Certbot cannot connect to `169.254.169.254`. Repeat these checks after Docker restart and EC2 reboot before starting production services.

Validate without printing a token or credential document: on the host and Rails container, make an IMDSv2 token request into a shell variable, request only `/latest/meta-data/iam/security-credentials/` with that token, discard the response body and report only the HTTP status. Expect `200` from host and Rails. From Nginx, PostgreSQL and Certbot, make the same bounded request and expect a timeout/denial; never request or display `/security-credentials/<role-name>`. Also run a read-only `HeadObject` for a known image test key using the Rails SDK and print only success/failure. Recheck after Docker restart and EC2 reboot.

The Docker build excludes local env files, master keys, credentials keys and developer storage. Only the encrypted `config/credentials.yml.enc` is tracked; its contents are not required by current application code.

## AWS CLI and permission preflight

On the operator workstation, these checks reveal no credentials or account identifier:

```sh
command -v aws
aws --version
aws configure list-profiles
if aws sts get-caller-identity --output json >/dev/null 2>&1; then
  echo "AWS CLI authentication is available for the selected profile."
else
  echo "AWS CLI authentication is not available; configure the approved profile."
fi
```

Select an approved profile with `AWS_PROFILE=<profile>`. Do not run `aws configure list`, `env`, `set -x`, or print `~/.aws/credentials`; do not paste credential files, access keys, session tokens, or unredacted command output into chat. `sts get-caller-identity` above is read-only and its response is discarded.

Before resource creation, use the IAM Policy Simulator in the console for the selected principal and verify only the required EC2/VPC/Elastic IP, `iam:PassRole`, S3 bucket/versioning/Object Lock/lifecycle, Route 53, and AWS Budgets actions. Check permission boundaries, organization SCPs and explicit denies as well; the simulator cannot override them. An optional read-only CLI connectivity check is `AWS_PROFILE=<profile> aws ec2 describe-vpcs --region ap-northeast-1 --max-results 5 >/dev/null`. This proves only that the identity can make that read call; it does not prove create permissions. Do not use trial resource creation to test permissions.

## Shared configuration changes

- `Gemfile` and `Gemfile.lock`: add `aws-sdk-s3` so Active Storage can use S3. This is a runtime dependency; development and test continue selecting disk storage.
- `config/database.yml`: production now reads the primary and three Solid connection URLs from environment variables. Development and test blocks are unchanged.
- `config/storage.yml` and `config/environments/production.rb`: define S3 as production-only while preserving the existing disk services for development/test. Existing CookieStore, CSRF, Pundit and image validations are unchanged.
- `.gitignore`: allow only the secret-free `.env.production.example` template through the existing env-file ignore rule.
- `deploy/nginx/https.conf.template`: permits 55 MiB request bodies to accommodate the app's maximum of ten images at 5 MiB each plus multipart form overhead; the Nginx default 1 MiB limit would reject valid image submissions.
- `compose.production.yml`, `deploy/nftables/onevel-imds.nft` and `deploy/systemd/onevel-imds-firewall.service`: isolate the app/database/proxy networks and persist a host IMDSv2 forwarding filter. The EC2 Docker service is ordered after that filter.

## First deployment and updates

AWS resource creation/configuration requires separate approval. Before deployment, confirm that EC2, its instance role, security group, Elastic IP, S3 buckets and DNS are ready. Route 53 must resolve `APP_HOST` to the Elastic IP, and ports 80/443 must be reachable for the ACME HTTP challenge.

On the EC2 host:

```sh
cp .env.production.example .env.production
chmod 600 .env.production
# Edit .env.production without printing its values.
deploy/scripts/deploy.sh
```

The script validates Compose, builds the images and starts PostgreSQL. Before `rails db:prepare`, it checks all four configured databases for existing public tables; if any are present, it completes an S3 backup of every configured database that exists. A backup failure stops deployment before migration. The backup script skips only databases that have not yet been created. The deploy script then starts Rails and Nginx, obtains the initial Let's Encrypt certificate, and verifies the Nginx configuration. Do not execute it until the approved production inputs and AWS CLI/instance-role access are ready. `db:prepare` does not drop/reset existing databases. Initial seed data comprises only prefectures, experiences and dog breeds; existing rows with the same keys are updated to the checked-in master values. Seeds do not create or update hotels, users or administrator accounts.

There is no production administrator creation flow in the repository. Create the first admin only through an approved one-time Rails console operation using a securely supplied password. Never put that password in seeds, command history, source files or the environment template.

For routine deploys, the script backs up initialized databases before migration. Verify scheduled backup health as well. Migration rollback is not assumed safe; a restore requires separate approval.

## TLS renewal and daily backups

Nginx serves ACME challenges from a named shared volume. Install the supplied systemd timers after deploying to `/opt/onevel`:

```sh
cd /opt/onevel
sudo cp deploy/systemd/onevel-backup.service deploy/systemd/onevel-backup.timer deploy/systemd/onevel-certbot-renew.service deploy/systemd/onevel-certbot-renew.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now onevel-backup.timer onevel-certbot-renew.timer
```

The backup timer runs daily at 03:00 UTC and the certificate-renewal check at 04:00 UTC, with a randomized delay of up to 15 minutes. Both timers use persistent catch-up after downtime. The renewal script restarts Nginx after Certbot finishes and checks the Nginx configuration. Automatic backup and renewal are not active until the units are installed. Monitor `systemctl list-timers`, `systemctl status onevel-backup.timer onevel-certbot-renew.timer`, and each corresponding service's journal.

## Databases and backups

The primary Rails database uses `DATABASE_URL`. The cache, queue and cable databases are `app_production_cache`, `app_production_queue` and `app_production_cable`, with schemas in `db/cache_schema.rb`, `db/queue_schema.rb` and `db/cable_schema.rb`. Their required `CACHE_DATABASE_URL`, `QUEUE_DATABASE_URL` and `CABLE_DATABASE_URL` connection strings initially target the same PostgreSQL service, and Rails' database preparation initializes them. They can later point to separate database hosts. Keep all four connection URLs synchronized with PostgreSQL credentials; URL-encode special characters in passwords.

Install AWS CLI v2 on EC2 and use the instance role. `deploy/scripts/backup.sh` creates custom-format dumps of the primary and any existing Solid databases, uploads them under `s3://$AWS_BACKUP_BUCKET/onevel/<UTC timestamp>/`, and exits nonzero on failure. The role needs upload/multipart permissions only; it cannot read the resulting objects. Configure the private backup bucket with Block Public Access, encryption, versioning, Governance Object Lock and the Lifecycle rules above. The script does not create AWS resources.

### Restoring one database from a selected S3 version

The EC2 role cannot read backup objects. On the operator workstation, use the separate human recovery role to identify and download a specific version. Keep command tracing off and use a private directory:

```sh
umask 077
mkdir -m 700 -p "$HOME/onevel-recovery"
aws s3api list-object-versions \
  --bucket "$BACKUP_BUCKET" \
  --prefix onevel/ \
  --query 'Versions[].{Key:Key,VersionId:VersionId,LastModified:LastModified,Size:Size}' \
  --output table
aws s3api get-object \
  --bucket "$BACKUP_BUCKET" \
  --key "$OBJECT_KEY" \
  --version-id "$VERSION_ID" \
  "$HOME/onevel-recovery/selected.dump" >/dev/null
sha256sum "$HOME/onevel-recovery/selected.dump" \
  > "$HOME/onevel-recovery/selected.dump.sha256"
scp "$HOME/onevel-recovery/selected.dump" \
  "$HOME/onevel-recovery/selected.dump.sha256" \
  ec2-user@"$APP_HOST":/var/tmp/
```

On EC2, stop the Rails web/Puma service; this also stops the Solid Queue worker. Leave PostgreSQL running. Verify the transferred checksum, select the exact target from the primary and three Solid databases, then run:

```sh
cd /opt/onevel
sha256sum --check /var/tmp/selected.dump.sha256
EXPECTED_SHA256="$(cut -d ' ' -f 1 /var/tmp/selected.dump.sha256)"
deploy/scripts/restore.sh \
  /var/tmp/selected.dump \
  onevel_production \
  "$EXPECTED_SHA256"
```

Use the target database actually configured in `.env.production` instead of `onevel_production` if it differs; the other allowed targets are `app_production_cache`, `app_production_queue` and `app_production_cable`. The script rejects non-configured targets, requires the target database to exist, verifies the expected SHA-256, asks PostgreSQL `pg_restore --list` to validate the custom-format archive, and refuses to proceed while Rails/Puma/Queue is running. It creates a mode-600 working copy under a mode-700 temporary directory and removes that copy on exit.

The script first asks for `BACKUP`, then uploads a fresh pre-restore backup of every existing configured database. If any dump or upload fails, restoration stops. Only after backup success does it ask for the exact target database name; `pg_restore` then replaces objects only in that selected database. The archive's embedded source database name must also match the selected target. Restore each additional DB separately with its corresponding dump and explicit target. Never restore to production without approval and a verified pre-restore backup. After each restore, verify representative records; after the full set, start the web service and check `/up`, login and Solid Queue health.

`pg_restore --list` checks that the file is a readable PostgreSQL archive and that its embedded source database name matches the selected target; the supplied SHA-256 checks transfer integrity against the operator-computed value. After verifying the restored data and application, securely remove `/var/tmp/selected.dump` and its checksum on EC2 and the operator workstation copy. Do not retain dumps in the repository or ordinary home directories.

## Operations

- Status: `docker compose --project-name onevel --file compose.production.yml --env-file .env.production ps`
- Logs: `docker compose --project-name onevel --file compose.production.yml --env-file .env.production logs --tail=200 web nginx db`
- Health: `curl -fsS https://$APP_HOST/up`
- Disk: `df -h` and `docker system df` (do not prune volumes)
- Memory: `free -h` and `docker stats --no-stream`
- Start/stop: use Compose `start`/`stop`; avoid `down -v`

Restrict inbound SSH to the operator IP and allow HTTP/HTTPS as required. Do not publish PostgreSQL, Puma or Vite ports. Set an AWS Budget alert before creating billable resources. If a migration, disk or database failure occurs, stop further writes and follow the approved backup/restore procedure; do not delete volumes or recreate databases as a shortcut.

## Future migration notes

- Move the same Vite build output to a private S3 origin and add CloudFront; keep `/api/*` and `/rails/active_storage/*` routed to Rails.
- Keep the public hostname and Route 53 record through cutover. Configure CloudFront to forward session cookies and CSRF request headers on API paths and never cache authenticated API responses.
- Preserve `_onevel_session`, `secret_key_base`, Secure/HttpOnly/SameSite=Lax attributes and CSRF token flow. Use an origin-only hostname with a valid certificate for CloudFront-to-EC2 HTTPS and restrict direct origin access.
- Move the primary and Solid databases to RDS only after connection URLs, backups and maintenance windows are tested.
- Add CloudWatch and GitHub Actions only as separately approved changes.
- Keep the prior EC2 deployment available for rollback. Revert DNS/origin routing only if the previous app and schema remain compatible with current data.
