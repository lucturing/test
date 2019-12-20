# README

## Dependencies

- Ruby 2.6.5 (check .ruby-version for the current version)
- We strongly suggest using RVM or RbEnv to manage your local isolated environments
- PostgreSQL 12
- Having the database of the Zeta PFM app on your local machine (sanitized) - this is a multi-db application

## Setup

1. Install bundler - `gem install bundler`
2. Run `bin/setup`
3. Open `.env` and change your database usernames and passwords
4. Finish running `bin/setup`
5. Now you can run the app with `bin/start` (uses Foreman and the Procfile.dev to load)

## Deployment Environments

1. Add staging with `git remote add staging https://git.heroku.com/zeta-wasabi-staging.git`
2. Add production with `git remote add staging https://git.heroku.com/zeta-wasabi-prod.git`

This app utilizes a deployment script in `bin`. You can deploy to any git remote environment by running `bin/deploy ENVIRONMENT` e.g. staging or production
