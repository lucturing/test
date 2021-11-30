module FboMigration
  class UserStatus
    EXCLUDED_USER_IDS = [2618, 4074, 1573, 1578, 2939, 1106]

    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def status
      unless user.accounts.miser.present? && user.partner.present?
        return 'skipped'
      end
      if user.id.in?(EXCLUDED_USER_IDS) ||
           user.partner.id.in?(EXCLUDED_USER_IDS)
        'skipped'
      elsif has_opted_in? && new_account_open? && completed_migration?
        'completed'
      elsif has_opted_in? && new_account_open?
        'migration_needed'
      elsif has_opted_in? && application_rejected?
        'rejected'
      elsif has_opted_in?
        'account_not_opened'
      else
        'not_opted_in'
      end
    end

    def has_opted_in?
      user.fbo_pending_migration.present?
    end

    def application_rejected?
      return false if new_account_open?
      apps = user.account_applications.where(bank_client: 'fbo')
      return false if apps.empty?
      apps.pluck(:status).include?('approved')
    end

    def new_account_open?
      fbo_account.present?
    end

    def completed_migration?
      fbo_account.last_current_balance > 0 ||
        fbo_account.last_available_balance > 0 ||
        user.fbo_pending_migration.status.in?(
          %w[funding_completed completed move_money_completed]
        ) || Transfer.where(to: fbo_account).not_canceled.not_errored.exists?
    end

    def fbo_account
      @fbo_account ||= user.accounts.fbo.last
    end
  end
end
