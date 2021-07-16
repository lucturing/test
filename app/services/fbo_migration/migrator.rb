module FboMigration
  class Migrator
    class Error < StandardError
    end

    MIGRATE_SETTINGS = 'migrate_settings'
    MIGRATE_FUNDING = 'migrate_funding'
    MOVE_MONEY = 'move_money'

    attr_reader :errors

    def initialize(user:, action:)
      @user = user
      @action = action
      @errors = []
    end

    def process
      case action
      when MIGRATE_SETTINGS
      when MIGRATE_FUNDING
      when MOVE_MONEY
      else
        raise Error, "Don't know how to perform action #{action}"
      end
    end

    private

    attr_reader :user, :action
  end
end
