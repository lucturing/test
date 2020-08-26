module Kpis
  class CohortData
    attr_reader :range_start, :range_end, :range_type, :cohort

    def initialize(cohort:, range_start: nil, range_end: nil, range_type: nil)
      @range_start = range_start
      @range_end = range_end
      @range_type = range_type
      @cohort = cohort
    end

    def present
      {
        apps_started_ct: primary_users.count,
        apps_submitted_ct: apps_submitted.count,
        avg_days_to_submit_app: avg_days_to_submit_app,
        apps_approved_ct: apps_approved.count,
        apps_rejected_ct: apps_rejected.count,
        apps_manually_reviewed_ct: apps_manually_reviewed.count,
        avg_days_to_approved_app: avg_days_to_approved_app,
        funded_accounts_ct: funded_accounts.count,
        funded_accounts_perc: funded_accounts_perc
      }
    end

    def primary_users
      return @users if @users
      @users = User.where(user_type: 'primary', cohort: cohort)
      @users = @users.where('created_at >= ?', range_start) if range_start
      @users = @users.where('created_at <= ?', range_end) if range_end
      @users
    end

    def apps_submitted
      @apps_submitted ||=
        AccountApplication.not_demo.where(
          'user_ids && ARRAY[?]',
          primary_users.pluck(:id).map(&:to_s)
        )
    end

    def apps_approved
      apps_submitted.where(status: Treasury::Apply::APPROVED_STATUS)
    end

    def apps_rejected
      apps_submitted.where(status: Treasury::Apply::REJECTED_STATUS)
    end

    def apps_manually_reviewed
      apps_submitted.where(status: Treasury::Apply::MANUAL_REVIEW)
    end

    def avg_days_to_submit_app
      seconds_between = []
      apps_submitted.map do |app|
        primary_user = app.users.order(:created_at).first
        seconds_between << app.created_at.to_i - primary_user.created_at.to_i
      end
      # return number of days as a float
      (
        '%.2f' %
          ((seconds_between.sum / seconds_between.length).to_f / 60 / 60 / 24)
      ).to_f
    end

    def avg_days_to_approved_app
      seconds_between = []
      apps_approved.map do |app|
        seconds_between << app.updated_at.to_i - app.created_at.to_i
      end
      # return number of days as a float
      (
        '%.2f' %
          ((seconds_between.sum / seconds_between.length).to_f / 60 / 60 / 24)
      ).to_f
    end

    def active_accounts
      @active_accounts ||=
        Account.not_demo.where(account_application: apps_approved)
    end

    def funded_accounts
      active_accounts.where.not(initially_funded_at: nil)
    end

    def funded_accounts_perc
      return 0 unless funded_accounts.count > 0
      ('%.2f' % ((funded_accounts.count.to_f / apps_approved.count) * 100)).to_f
    end
  end
end
