# README

- [Dependencies](#dependencies)
- [Setup](#setup)
  - [PFM User Data](#pfm-user-data)
- [Deployment Environments](#deployment-environments)
- [Documentation](#Documentation)

# Dependencies

- Ruby 2.6.5 (check .ruby-version for the current version)
- We strongly suggest using RVM or RbEnv to manage your local isolated environments
- PostgreSQL 14
- Having the database of the [Zeta PFM app](https://github.com/AskZeta/Zeta) on your local machine (sanitized) - this is a multi-db application

# Setup

1. Set up & clone the `preprod` database for the [Zeta PFM (aka Money Manager)](https://github.com/AskZeta/Zeta) application
   - Follow the instructions in that README to ensure you have ImageMagick installed.
2. Install bundler - `gem install bundler`
3. Run `bin/setup`
4. Open `.env` and change your database usernames and passwords
5. Finish running `bin/setup`
6. Now you can run the app with `bin/start` (uses Foreman and the Procfile.dev to load)

## PFM User Data

As noted above, this is a multi-db application. Wasabi relies on PFM for user data, and if the two databases get out of sync, you'll see mismatched user records and have difficulty developing locally. This is reflected in the 1:1 relationship between the [PfmUser](app/models/pfm_user.rb) and [User](app/models/user.rb) models. To set yourself up for success:

* If cloning pre-production data, ensure that your PFM DB is set up prior to developing in Wasabi.
* Note that Wasabi's `schema:load`, `db:drop`, and other DB tasks **will affect the PFM database!** If this happens, you will need to repopulate the PFM database as well as Wasabi's own.

### To use Rails ERD

1. Install graphviz - `brew install graphviz`
2. run `bundle exec erd`

# Deployment Environments

1. Add staging with `git remote add staging https://git.heroku.com/zeta-wasabi-staging.git`
2. Add preprod with `git remote add preprod https://git.heroku.com/zeta-wasabi-preprod.git`
3. Add production with `git remote add production https://git.heroku.com/zeta-wasabi-prod.git`

This app utilizes a deployment script in `bin`. You can deploy to any git remote environment by running `bin/deploy ENVIRONMENT` e.g. staging or production

# Documentation

Please browse the `docs` folder for relevant scripts and documents to help with normal bank operations.