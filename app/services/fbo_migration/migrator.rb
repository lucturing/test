module FboMigration
  class Migrator
    class Error < StandardError
    end

    UPDATE_STATUS = 'update_status'
    MIGRATE_SETTINGS = 'migrate_settings'
    MIGRATE_FUNDING = 'migrate_funding'
    MOVE_MONEY = 'move_money'

    attr_reader :errors

    def initialize(user:, status:)
      @user = user
      @status = status
      @errors = []
    end

    def process
      unless migration&.opt_in_complete?
        raise Error, "User #{user.id} has not yet opted in"
      end

      case action
      when UPDATE_STATUS
        user.fbo_pending_migration.update(status: status)
      when MIGRATE_SETTINGS
        1
      when MIGRATE_FUNDING
        2
      when MOVE_MONEY
        3
      end
    end

    private

    attr_reader :user, :status

    def migration
      @migration ||= user.fbo_pending_migration
    end

    def action
      case status
      when 'unstarted', 'started', 'card_activated'
        UPDATE_STATUS
      else
        raise Error, "Don't know how to handle status #{status}"
      end
    end
  end
end
