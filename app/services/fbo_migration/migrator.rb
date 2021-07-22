module FboMigration
  class Migrator
    UPDATE_STATUS = 'update_status'
    MIGRATE_SETTINGS = 'migrate_settings'
    MIGRATE_FUNDING = 'migrate_funding'
    MOVE_MONEY = 'move_money'

    attr_reader :errors
    delegate :statuses, to: FboPendingMigration

    def initialize(user:, status:)
      @user = user
      @status = status
      @errors = []
    end

    def process
      validate!

      case action
      when UPDATE_STATUS
        user.fbo_pending_migration.update(status: status)
      when MIGRATE_SETTINGS
        FboMigration::Migrators::Settings.new(
          user: user,
          from_account: miser_account
        ).migrate!
      when MIGRATE_FUNDING
        FboMigration::Migrators::Funding.new(
          user: user,
          from_account: miser_account
        ).migrate!
      when MOVE_MONEY
        FboMigration::Migrators::MoveMoney.new(
          user: user,
          from_account: miser_account
        ).migrate!
      end
    end

    private

    attr_reader :user, :status

    def migration
      @migration ||= user.fbo_pending_migration
    end

    def miser_account
      user.accounts.miser.find(&:has_migration?)
    end

    def action
      case status
      when *statuses.values_at(
             *%i[unstarted started card_activated completed partner_completed]
           )
        UPDATE_STATUS
      when statuses[:settings_started]
        MIGRATE_SETTINGS
      when *statuses.values_at(*%i[funding_started partner_funding_started])
        MIGRATE_FUNDING
      when statuses[:move_money_started]
        MOVE_MONEY
      else
        raise FboMigration::Error, "Don't know how to handle status #{status}"
      end
    end

    def validate!
      unless migration&.opt_in_complete?
        raise FboMigration::Error, "User #{user.id} has not yet opted in"
      end

      if miser_account.blank?
        raise FboMigration::Error,
              "Cannot locate migrated miser account for user #{user.id}"
      end
    end
  end
end
