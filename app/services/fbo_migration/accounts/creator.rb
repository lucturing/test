# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  module Accounts
    class Creator
      class SsnMismatchError < StandardError
      end
      class MissingOptIn < StandardError
      end
      class ApplicationSubmitFailed < StandardError
      end

      attr_reader :errors, :account_application, :override_app_ikey

      def initialize(miser_account:, override_app_ikey: false)
        @miser_account = miser_account
        @override_app_ikey = override_app_ikey
        @users = miser_account.users
        @errors = []
        @person_applications = []
        @address_changes = []
      end

      def process
        if miser_account.migration_to_started?
          ErrorLog.create(
            no_notify: true,
            location: "#{self.class}#perform",
            source: miser_account,
            message:
              "Account #{
                miser_account.id
              } already has a migration in progress.",
            data: {
              account_id: miser_account.id,
              errors: []
            }
          )

          return false
        end

        ActiveRecord::Base.transaction(requires_new: true) do
          # If we encounter an error before account application submittal, we can retry without consequence
          mark_migrations_started
          set_ssn_token_on_profile
          update_addresses
        end
        submit_person_applications
        submit_account_application
        feed_the_bird
        true
      rescue MissingOptIn,
             SsnMismatchError,
             ApplicationSubmitFailed,
             Migratable::InvalidMigration => e
        errors << e
        miser_account.fbo_pending_migrations.each(&:account_creation_error!)
        false
      end

      private

      attr_reader :miser_account, :users, :person_applications

      def mark_migrations_started
        miser_account.start_migration_to!
        miser_account.team.start_migration_to!(to: fbo_team)
      end

      def set_ssn_token_on_profile
        users.each do |u|
          if u.fbo_pending_migration.blank? ||
               !u.fbo_pending_migration.opt_in_complete?
            raise MissingOptIn, "User ##{u.id} has not opted in to FBO account"
          end

          if u.profile.ssn_last_4 != u.fbo_pending_migration.ssn_last_4
            raise SsnMismatchError,
                  "User ##{u.id} has mismatched SSN last 4, aborting migration"
          end
          u.profile.update!(ssn_token: u.fbo_pending_migration.ssn_token)
        end
      end

      def update_addresses
        users.each do |u|
          migration = u.fbo_pending_migration
          if migration.information_updated?
            u.profile.update!(**migration.address_fields)
          end
        end
      end

      def submit_person_applications
        return unless person_applications.empty?

        results = pa_submitters.map(&:process)
        if results.include?(false)
          raise ApplicationSubmitFailed,
                "Person Application submission failed for users (#{
                  users.pluck(:id).join(', ')
                })"
        end
        @person_applications = pa_submitters.map(&:pa)
      rescue ::Treasury::Errors::PersonApplicationError,
             ApplicationSubmitFailed => e
        rollback_team_and_account_creation

        case e
        when ApplicationSubmitFailed
          raise e
        else
          raise(
            ApplicationSubmitFailed,
            "Person Application submission failed for users (#{
              users.pluck(:id).join(', ')
            }): #{e}"
          )
        end
      end

      def submit_account_application
        unless account_application_submitter.valid?
          @errors += account_application_submitter.errors
          return false
        end

        account_application_submitter.process
        @account_application = account_application_submitter.account_application

        unless account_application_submitter.success?
          raise ApplicationSubmitFailed,
                account_application_submitter
                  .errors
                  .flat_map(&:values)
                  .join(', ')
        end
      end

      def account_application_submitter
        @account_application_submitter ||=
          AccountApplications::Submitter.new(
            user_application: person_applications.first,
            partner_application: person_applications.last,
            team_id: fbo_team.id,
            skip_notifications: true,
            automatically_issue_cards: true,
            override_ikey: override_app_ikey
          )
      end

      def fbo_team
        @fbo_team ||=
          begin
            creator =
              Teams::Creator.new(
                members: users,
                name: miser_account.team.name,
                creator: users.first
              )
            creator.create
            creator.result
          end
      end

      def feed_the_bird
        Canary::Feeder.trigger(
          'fbo_migrations.account_migration_checker',
          {
            id: account_application.id,
            previous_account_id: miser_account.id,
            team_id: fbo_team.id,
            async: true,
            wait_until: 5.minutes.from_now
          }
        )
      end

      def pa_submitters
        @pa_submitters ||=
          users.map do |user|
            PersonApplications::Submitter.new(
              person_application:
                user.person_applications.create(
                  bank_client: Vault::Client::TP_FBO_KEY
                )
            )
          end
      end

      def rollback_team_and_account_creation
        miser_account.object_migration_to.destroy!
        miser_account.team.migrated_to.destroy!
        miser_account.team.object_migration_to.destroy!
      end
    end
  end
end
