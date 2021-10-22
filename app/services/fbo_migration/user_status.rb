module FboMigration
  class UserStatus
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def user_ids_who_need_to_retain_access
      [
        7,
        277,
        278,
        217,
        440,
        1676,
        3008,
        1028,
        3007,
        1482,
        873,
        859,
        784,
        2890,
        1036,
        1719,
        333,
        464,
        432,
        1565,
        187,
        168,
        846,
        931,
        1579,
        860,
        1028,
        583,
        1482,
        1514,
        1475,
        2582,
        2970,
        1169,
        2509,
        4185
      ]
    end

    def status
      unless user.accounts.miser.present? && user.partner.present?
        return 'skipped'
      end
      if user.id.in?(user_ids_who_need_to_retain_access) ||
           user.partner.id.in?(user_ids_who_need_to_retain_access)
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
