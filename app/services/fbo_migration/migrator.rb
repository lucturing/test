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
          rename_old_team
          FboMigration::Migrators::EnsureTeamLimited.new(
            user: user,
            from_account: miser_account,
            status: status
          )
        end
      migrator.process
      send_checklist_emails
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

    def new_team
      @new_team ||= miser_account.team.migrated_to
    end

    def send_checklist_emails
      return if new_team.blank?

      new_team.members.map do |user|
        return unless should_send_checklist_email?(user: user, team: new_team)

        FboOptInMailer.upgrade_checklist(
          user: user,
          account: miser_account,
          team_name: new_team.name
        ).deliver
      end
    end

    def should_send_checklist_email?(user:, team:)
      migration.reload
      eligible_to_send = migration.completed? || migration.partner_completed?
      return false unless eligible_to_send

      begin
        IdempotencyKey.create(
          key: "fbo-migration-checklist-email-#{team.id}-#{user.id}",
          location: self.class.name,
          user_id: user.id
        )
      rescue ActiveRecord::RecordNotUnique
        false
      end
    end

    def rename_old_team
      new_team&.migrated_from&.update(name: 'Old Account')
    end
  end
end
