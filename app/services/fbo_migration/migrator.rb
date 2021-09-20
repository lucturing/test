module FboMigration
  class Migrator
    UPDATE_STATUS = 'update_status'
    MIGRATE_SETTINGS = 'migrate_settings'
    MIGRATE_FUNDING = 'migrate_funding'
    MOVE_MONEY = 'move_money'
    LIMIT_OLD_TEAM = 'limit_old_team'

    attr_reader :errors
    delegate :statuses, to: FboPendingMigration

    def initialize(user:, status:)
      @user = user
      @status = status
      @errors = []
    end

    def process
      validate!

      if action == UPDATE_STATUS
        return user.fbo_pending_migration.update(status: status)
      end

      migrator =
        case action
        when MIGRATE_SETTINGS
          FboMigration::Migrators::Settings.new(
            user: user,
            from_account: miser_account
          )
        when MIGRATE_FUNDING
          FboMigration::Migrators::Funding.new(
            user: user,
            from_account: miser_account,
            status: status
          )
        when MOVE_MONEY
          FboMigration::Migrators::MoveMoney.new(
            user: user,
            from_account: miser_account
          )
        when LIMIT_OLD_TEAM
          FboMigration::Migrators::EnsureTeamLimited.new(
            user: user,
            from_account: miser_account,
            status: status
          )
          # hi anna
          # user
          #   .teams
          #   .first
          #   .users
          #   .map do |user|
          #     FboOptInMailer.upgrade_checklist(
          #       user: user,
          #       account: miser_account,
          #       team_name: user.teams.first.name
          #     ).deliver
          #   end
        end
      migrator.process
      @errors += migrator.errors
    end

    private

    attr_reader :user, :status

    def migration
      @migration ||= user.fbo_pending_migration
    end

    def miser_account
      @miser_account ||= migration.account
    end

    def action
      case status
      when statuses[:settings_started]
        MIGRATE_SETTINGS
      when *statuses.values_at(*%i[funding_started partner_funding_started])
        MIGRATE_FUNDING
      when statuses[:move_money_started]
        MOVE_MONEY
      when *statuses.values_at(
             *%i[move_money_completed completed partner_completed]
           )
        LIMIT_OLD_TEAM
      else
        UPDATE_STATUS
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
