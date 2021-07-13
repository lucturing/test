module FboMigration
  module Accounts
    class Creator
      class SsnMismatchError < StandardError; end
      class MissingOptIn < StandardError; end
      class ApplicationSubmitFailed < StandardError; end

      attr_reader :errors, :account_application

      def initialize(miser_account:)
        @miser_account = miser_account
        @users = miser_account.users
        @errors = []
        @person_applications = []
        @address_changes = []
      end

      def process
        mark_migrations_started
        set_ssn_token_on_profile
        update_addresses
        submit_person_applications
        submit_account_application

        if account_application_submitter.status ==
             Treasury::Utils::APPROVED_STATUS
          FboMigration::Accounts::ApplicationChecker.new(
            account_application: account_application, team_id: fbo_team.id
          )
        else
          poll_for_application_approval
        end

        feed_the_bird
        true
      rescue MissingOptIn,
             SsnMismatchError,
             ApplicationSubmitFailed,
             Migratable::InvalidMigration,
             ::Treasury::Errors::PersonApplicationError => e
        errors << e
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
          if u.fbo_pending_migration.blank?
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
                "AccountApplication ##{
                  account_application.id
                } was not submitted to TP."
        end
      end

      def account_application_submitter
        @account_application_submitter ||=
          FboMigration::Accounts::ApplicationSubmitter.new(
            user_pa: person_applications.first,
            partner_pa: person_applications.last
          )
      end

      def poll_for_application_approval
        FboMigration::AccountApplicationUpdaterJob.set(wait: 30.seconds)
          .perform_later(
          account_application_id: account_application.id, team_id: fbo_team.id
        )
      end

      def fbo_team
        @fbo_team ||=
          begin
            creator =
              Teams::Creator.new(
                members: users,
                name: users.first.team_name,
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
    end
  end
end
