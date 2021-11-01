module FboMigration
  class UserStatus
    attr_reader :user

    def initialize(user:)
      @user = user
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

    def user_ids_who_need_to_retain_access
      [
        7,
        112,
        168,
        187,
        217,
        240,
        243,
        277,
        278,
        331,
        333,
        432,
        440,
        464,
        578,
        583,
        690,
        694,
        777,
        784,
        846,
        859,
        860,
        873,
        931,
        1015,
        1028,
        1036,
        1039,
        1049,
        1169,
        1213,
        1302,
        1475,
        1482,
        1490,
        1514,
        1559,
        1565,
        1571,
        1578,
        1579,
        1670,
        1676,
        1719,
        1772,
        2180,
        2460,
        2509,
        2575,
        2582,
        2618,
        2770,
        2803,
        2890,
        2970,
        2988,
        3007,
        3008,
        3092,
        3199,
        3251,
        3642,
        3816,
        4185,
        4643
      ]
    end
  end
end
