# README

- [Dependencies](#dependencies)
- [Setup](#setup)
  - [PFM User Data](#pfm-user-data)
- [Deployment Environments](#deployment-environments)
- [Handling Encryption Keys](#handling-encryption-keys)
  - [To generate a new key:](#to-generate-a-new-key)
  - [To add a new encryptable column:](#to-add-a-new-encryptable-column)
  - [To rotate encryption keys](#to-rotate-encryption-keys)
- [Faking Transaction Data](#faking-transaction-data)

# Dependencies

- Ruby 2.6.5 (check .ruby-version for the current version)
- We strongly suggest using RVM or RbEnv to manage your local isolated environments
- PostgreSQL 12
- Having the database of the [Zeta PFM app](https://github.com/AskZeta/Zeta) on your local machine (sanitized) - this is a multi-db application


# Setup

1. Set up & clone the `preprod` database for the [Zeta PFM (aka Money Manager)](https://github.com/AskZeta/Zeta) application
   - Follow the instructions in that README to ensure you have ImageMagick installed.
2. Install bundler - `gem install bundler`
  - On newer Macs, you may need to [install `puma` < 5.0 separately with additional flags](https://github.com/puma/puma/issues/2304#issuecomment-664448309).
3. Run `bin/setup`
4. Open `.env` and change your database usernames and passwords
5. Finish running `bin/setup`
6. Now you can run the app with `bin/start` (uses Foreman and the Procfile.dev to load)

## PFM User Data

As noted above, this is a multi-db application. Wasabi relies on PFM for user data, and if the two databases get out of sync, you'll see mismatched user records and have difficulty developing locally. This is reflected in the 1:1 relationshi between the [PfmUser](app/models/pfm_user.rb) and [User](app/models/user.rb) models. To set yourself up for success:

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

# Handling Encryption Keys

We use (Strongbox)[https://github.com/spikex/strongbox] for encryption of fields in Rails. Keys are managed through config vars

## To generate a new key:

1. From a shell in the Rails root directory, run `openssl genrsa -des3 -out config/private.pem 2048`. Get or set the passphrase in 1password (SUPER IMPORTANT) - use a strong passcode
2. Run `openssl rsa -in config/private.pem -out config/public.pem -outform PEM -pubout` - you will need to enter the passphrase
3. Now concat the files with `cat config/private.pem config/public.pem >> config/keypair.pem`
4. Copy the contents of `config/keypair.pem` and put them in your config on heroku or in your local .env
5. NOTE: BE SURE to `URI.encode` the keypair contents for use in local .env and Heroku ENV or the newlines won't escape properly.

## To add a new encryptable column:

This assumes key generation and management is already done.

1. Generate a migration for the field addition. The migration should look like the following:

```ruby
add_column :profiles, :field, :binary
add_column :profiles, :field_key, :binary
add_column :profiles, :field_iv, :binary
```

Replace the string `field` with the name of your attribute.

2. Encryption logic is handled by additing the following macro to your model:

```ruby
encrypt_with_public_key :field, key_pair: URI.decode(ENV.fetch('SEC_KEY_1'))
```

3. Add accessor and logging methods for the field

```ruby
def decrypted_field(decrypter:, reason: nil)
  log =
    DecryptionLog.new(
      decrypter: decrypter, source: self, field: 'field', notes: reason
    )
  if decryption_authorized(decrypter)
    log.result = 'authorized'
    log.save
    field.decrypt(ENV['SEC_PASS_1'])
  else
    log.result = 'unauthorized'
    log.save
    raise UnauthorizedDecryptionAttempt.new(
            "#{decrypter.class} ##{
              decrypter.id
            } cannot decrypt 'field' on Profile ##{id}"
          )
  end
end

# update this for specific decryption authorization logic
def decryption_authorized(decrypter)
  return true if decrypter.respond_to?(:can_decrypt?) && decrypter.can_decrypt?
end
```

## To rotate encryption keys

This is a problem that an automated solution will need created for. At a high level:

1. Encrypted data by the key being rotated needs decrypted
2. That original data is then encrypted with the new key and stored in place of the existing one.

For a model like Profile, this solution would look like this:

1. Add a new env key for `OLD_SEC_KEY_1` and `OLD_SEC_PASS_1`
2. Create a new model called ProfileTemp that looks like the following:

```ruby
class ProfileTemp < ApplicationRecord
  self.table_name = 'profiles'

  encrypt_with_public_key :field, key_pair: ENV.fetch('OLD_SEC_KEY_1')
end
```

3. Run code like such:

```ruby
ProfileTemp.order(:id).map do |temp|
  profile = Profile.find_by(id: temp.id)

  raw = temp.secure_field.decrypt(ENV['OLD_SEC_PASS_1'])
  DecryptionLog.create(
    decrypter: Admin.system,
    source: profile,
    field: 'secure_field',
    notes: 'MM/DD/YYYY key rotation',
    result: 'authorized'
  )

  profile.update(secure_field: raw) if profile
end
```

4. Once completed, remove the ProfileTemp model.

#### Notes:

- Because we need to decrypt then re-encypt the fields, and need to have the new keys online
  to regenerate the encrypted data, its best to do this in OFFLINE mode - being do it during a maintenance
  window, and take the whole app offline

- Create a database backup before you do this incase keys get butchered and you have to restore data from backup

# Faking Transaction Data

First, go through onboarding, create a user with an account and all that jazz.
Go into a rails console, and execute:

```ruby
a = Account.last # or whatever account you want to generate data for
Fake::Transactions.new(account: a, months_to_generate: 2).run
```
