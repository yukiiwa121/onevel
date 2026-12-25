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

Scope image access to the image bucket's object ARN for `s3:GetObject`, `s3:PutObject` and `s3:DeleteObject`. Scope backup access to `s3:PutObject`, `s3:GetObject`, `s3:AbortMultipartUpload` and `s3:ListMultipartUploadParts` on only the `onevel/*` object prefix of the backup bucket. Do not grant bucket administration, `s3:DeleteObject` or `s3:DeleteObjectVersion` on the backup bucket, or access to other buckets. Block public access on both buckets.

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

**Backup permission limitation:** the host backup script and Rails SDK use the same EC2 instance profile. Any S3 backup permissions granted to that role are consequently usable from Rails while Rails can reach IMDS; a bucket policy cannot distinguish the two processes sharing the same role session. For the MVP, reduce impact by denying the instance role all backup-object deletion/version deletion, enabling backup-bucket versioning, and setting a 30-day S3 Object Lock default retention in Compliance mode with a matching lifecycle policy. Keep bucket administration and retention changes out of the instance role. This protects retained versions from deletion/overwrite during retention but does **not** prevent Rails from reading backups or uploading a new version. If that residual access is unacceptable, stop before deployment and design a separate host-only backup credential boundary (for example, a separately reviewed credential broker or backup host); do not claim the shared-role design isolates backup permissions.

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

Install AWS CLI v2 on EC2 and use the instance role. `deploy/scripts/backup.sh` creates custom-format dumps of the primary and any existing Solid databases, uploads them under `s3://$AWS_BACKUP_BUCKET/onevel/<UTC timestamp>/`, and exits nonzero on failure. Alert on service failures. Configure the private backup bucket with Block Public Access, encryption and a reviewed 30-day expiration lifecycle rule; the script does not create AWS resources.

Restore syntax:

```sh
deploy/scripts/restore.sh s3://bucket/key.dump target_database
```

The script requires the Rails web/Puma service (including its Solid Queue worker) to be stopped, then requires typing the exact target database name and replaces rows in that database. Never restore into production without separate approval and a verified pre-restore backup. Test restores only in an independent Compose project with its own PostgreSQL volume. After an approved production restore, start the web service again and verify `/up`, login and representative records.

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
