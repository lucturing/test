require 'csv'

module Reports
  module Handlers
    class UserIndexCsv
      include MathHelper
      include ApplicationHelper
      attr_reader :report
      delegate :generation_date, to: :report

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
          'Application Started At',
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
          'Card Tx Count',
          'Card Tx Sum',
          "Card Tx Interchange (#{
            Kpis::DashboardData::INTERCHANGE_RATE * 100
          }%",
          'Has Bill Reserve',
          'Has Goals',
          'Has Recurring Credit',
          'Account Has DirDep',
          'Last DirDep Date',
          'Avg Daily Balance',
          'Primary is PFM',
          'Partner is PFM',
          'Primary First Product',
          'Partner First Product',
          'Application Submitted Att'
        ]
      end

      def row_data_for(user)
        account = user.main_account
        account_app = user.account_applications.last
        has_current_trans =
          if account.present?
            account.trans.where.not(name: 'Savings Boost').where(
              occurred_at:
                generation_date.beginning_of_month..generation_date.end_of_month
            ).present?
          else
            false
          end

        first_funded_amount =
          if account
            account.trans.not_hold.credit.order(:occurred_at).first
              &.amount_in_cents
          else
            nil
          end

        trans_in_range =
          if account
            account.trans.real.where(
              created_at:
                generation_date.utc.beginning_of_month..generation_date.utc
                  .end_of_month
            )
          else
            Tran.none
          end

        real_trans = trans_in_range.not_hold
        has_dir_dep =
          account ? account.trans.real.direct_deposit.exists? : false
        last_dir_dep =
          if account
            account.trans.real.direct_deposit.order(:occurred_at).last
          else
            nil
          end

        total_credits =
          if account
            real_trans.credit.where.not(name: 'Savings Boost')
          else
            Tran.none
          end
        total_credits_without_interest = total_credits.sum(:amount_in_cents)
        total_debits = account ? real_trans.debit : Tran.none
        sum_of_total_debits = total_debits.sum(:amount_in_cents).abs
        card_tx_sum = trans_in_range.hold.sum(:amount_in_cents)
        debit_interchange = card_tx_sum * Kpis::DashboardData::INTERCHANGE_RATE

        has_recurring_trans =
          if account
            RecurringTransfer.where(
              creator_id: account.user_ids, from_type: 'Counterparty'
            ).active.exists?
          else
            false
          end

        avg_account_balance =
          if !account
            0
          else
            avg(
              account.balance_snapshots.where(
                recorded_at:
                  generation_date.utc.beginning_of_month..generation_date.utc
                    .end_of_month
              ).pluck(:current_balance)
            )
          end

        user_first_product =
          if user.pfm_user.claimed_on &&
               user.pfm_user.claimed_on < user.created_at
            'MM'
          else
            'JC'
          end

        partner_first_product =
          if !user.partner
            ''
          elsif user.partner.pfm_user.claimed_on &&
                user.partner.pfm_user.claimed_on < user.partner.created_at
            'MM'
          else
            'JC'
          end
        [
          user.id,
          user.first_name,
          user.last_name,
          user.email,
          user.cohort&.name,
          user.partner&.id,
          user.partner&.first_name,
          user.partner&.last_name,
          user.partner&.email,
          user.account_applications.order(:created_at).last&.status,
          user.created_at.to_date,
          account&.status,
          user.relationships.active.last&.id,
          user.invitations.last&.created_at&.to_date,
          user.partner&.created_at&.to_date,
          new_session_count(user: user, scope: 'month'),
          new_session_count(user: user.partner, scope: 'month'),
          new_session_count(user: user, scope: 'week'),
          new_session_count(user: user.partner, scope: 'week'),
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
          trans_in_range.hold.count,
          cents_to_dollars_string(card_tx_sum),
          cents_to_dollars_string(debit_interchange),
          user.bills.present?,
          user.goals.present?,
          has_recurring_trans,
          has_dir_dep,
          last_dir_dep&.occurred_at&.iso8601,
          cents_to_dollars_string(avg_account_balance),
          user.pfm_user.env_initialized_on.present?,
          user.partner&.pfm_user&.env_initialized_on.present?,
          user_first_product,
          partner_first_product,
          user.account_applications.order(:created_at).last&.created_at&.iso8601
        ]
      end

      private

      def new_session_count(user:, scope: 'month')
        return 0 unless user
        range =
          if scope == 'month'
            [
              generation_date.utc.beginning_of_month,
              generation_date.utc.end_of_month
            ]
          else
            [
              generation_date.utc.beginning_of_week,
              generation_date.utc.end_of_week
            ]
          end

        AnalyticsEvent.where(
          user: user,
          created_at: range.first..range.last,
          name: 'new-user-session'
        ).group('DATE(created_at)').pluck('DATE(created_at)').count
      end

      def file_name
        @file_name ||=
          "#{report.name}-#{generation_date.to_date}-#{Time.now.utc.to_i}"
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
