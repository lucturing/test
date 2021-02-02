require 'csv'

module Reports
  module Handlers
    class UserIndexCsv
      include ApplicationHelper
      attr_reader :report

      def initialize(report:)
        @report = report
      end

      def csv_data
        return @data if @data
        @data = [header]
        users.find_each { |user| @data << row_data_for(user) }
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << header.to_csv
          users.find_each { |user| f << row_data_for(user).to_csv }
        end
      end

      def process
        generate_csv_file
        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.now.utc)
        else
          Raven.capture_message(
            "report ##{report.id} could not finish processing"
          )
        end
      end

      def upload_file
        SecureFiles::AdminReportUploader.new(
          file: File.open(file_path), report: report
        ).process
      end

      def header
        [
          'ID',
          'FName',
          'LName',
          'Email',
          'Cohort Name',
          'Partner ID',
          'Partner FName',
          'Partner LName',
          'Partner Email',
          'Application Status',
          'Account Status',
          'Relationship ID',
          'Partner Invited At',
          'Partner Joined At',
          'Primary Sessions This Month (# days)',
          'Partner Sessions This Month (# days)',
          'Primary Sessions Last 7 Days (# days)',
          'Partner Sessions Last 7 Days (# days)',
          'Account Created At',
          'Account Funded At',
          'First Funded Amount',
          'Current Balance',
          'First Credited At',
          'First Debited At',
          'Total Monthly Debits',
          'Total Monthly Credits',
          'Sum of Total Monthly Debits',
          'Sum of Total Monthly Credits No Interest',
          'Debit Interchange',
          'Has Bill Reserve',
          'Has Goals',
          'Has Recurring Credit'
        ]
      end

      def row_data_for(user)
        account = user.main_account
        account_app = user.account_applications.last
        has_current_trans =
          if account.present?
            account.trans.where.not(name: 'Savings Boost').where(
              occurred_at:
                Date.today.beginning_of_month..Date.today.end_of_month
            ).present?
          else
            false
          end

        monthly_primary_logins = new_session_count(user: user, scope: 'month')

        weekly_primary_logins = new_session_count(user: user, scope: 'week')

        monthly_partner_logins =
          new_session_count(user: user.partner, scope: 'month')

        weekly_partner_logins =
          new_session_count(user: user.partner, scope: 'week')

        first_funded_amount =
          if account
            account.trans.not_hold.credit.order(:occurred_at).first
              &.amount_in_cents
          else
            nil
          end

        trans_in_range =
          if account
            account.trans.where(
              created_at:
                Time.now.utc.beginning_of_month..Time.now.utc.end_of_month
            )
          else
            Tran.none
          end

        real_trans = trans_in_range.not_hold

        total_credits =
          if account
            real_trans.credit.where.not(name: 'Savings Boost')
          else
            Tran.none
          end
        total_credits_without_interest = total_credits.sum(:amount_in_cents)
        total_debits = account ? real_trans.debit : Tran.none
        sum_of_total_debits = total_debits.sum(:amount_in_cents).abs
        debit_interchange =
          trans_in_range.hold.sum(:amount_in_cents) *
            Kpis::DashboardData::INTERCHANGE_RATE

        has_recurring_trans =
          RecurringTransfer.where(
            creator_id: [user.id, user.partner&.id].compact
          ).active.exists?

        [
          user.id,
          user.first_name,
          user.last_name,
          user.email,
          user.cohort.name,
          user.partner&.id,
          user.partner&.first_name,
          user.partner&.last_name,
          user.partner&.email,
          user.account_applications[0]&.status,
          account&.status,
          user.relationships.active.last&.id,
          user.invitations.last&.created_at&.to_date,
          user.partner&.created_at&.to_date,
          monthly_primary_logins,
          monthly_partner_logins,
          weekly_primary_logins,
          weekly_partner_logins,
          account&.created_at&.to_date,
          account&.initially_funded_at&.to_date,
          cents_to_dollars_string(first_funded_amount),
          cents_to_dollars_string(account&.last_current_balance),
          account&.first_transaction_at&.to_date,
          account&.first_debited_at&.to_date,
          total_debits.count,
          total_credits.count,
          cents_to_dollars_string(sum_of_total_debits),
          cents_to_dollars_string(total_credits_without_interest),
          cents_to_dollars_string(debit_interchange),
          account&.bill_reserve_target_in_cents.to_i > 0,
          user.goals.present?,
          has_recurring_trans
        ]
      end

      private

      def new_session_count(user:, scope: 'month')
        return 0 unless user
        range =
          if scope == 'month'
            [Time.now.utc.beginning_of_month, Time.now.utc.end_of_month]
          else
            [6.days.ago.beginning_of_day, Time.now.utc.end_of_day]
          end

        AnalyticsEvent.where(
          user: user,
          created_at: range.first..range.last,
          name: 'new-user-session'
        ).group('DATE(created_at)').pluck('DATE(created_at)').count
      end

      def file_name
        @file_name ||= "#{report.name}-#{Time.now.utc.to_i}"
      end

      def file_path
        @file_path ||= "#{Rails.root}/tmp/#{file_name}.csv"
      end

      def users
        @users ||= User.where(user_type: 'primary')
      end
    end
  end
end
