module Reports
  module Handlers
    class UserIndexRow
      include MathHelper
      include ApplicationHelper
      attr_reader :user, :generation_date

      def initialize(user:, generation_date:)
        @user = user
        @generation_date = generation_date
      end

      def account
        @account ||= user.accounts.order(created_at: :asc).first
      end

      def range_start
        (generation_date - 30.days).beginning_of_day
      end

      def range_end
        generation_date.end_of_day
      end

      def to_h
        h = {}
        [
          contact_data,
          application_data,
          engagement_data,
          account_data,
          version_data,
          fbo_opt_in_data,
          user_and_partner_data,
          transfer_data
        ].map { |d| h.merge!(d) }
        h
      end

      def transfer_data
        first_transfer_at =
          if account
            account&.first_transfer_scheduled_at&.to_date ||
              Transfer
                .where(account: account, from_type: 'Counterparty')
                .order(:created_at)
                .first
                &.created_at
          else
            nil
          end

        { 'First Funding Transfer At' => first_transfer_at }
      end

      def version_data
        {
          'user_app_version' => user.last_app_version.to_i.to_s.split.join('.'),
          'partner_app_version' =>
            user.partner&.last_app_version.to_i.to_s.split.join('.')
        }
      end

      def contact_data
        {
          'ID' => user.id,
          'FName' => user.first_name,
          'LName' => user.last_name,
          'Email' => user.email,
          'Cohort Name' => user.cohort&.name,
          'Partner ID' => user.partner&.id,
          'Partner FName' => user.partner&.first_name,
          'Partner LName' => user.partner&.last_name,
          'Partner Email' => user.partner&.email,
          'Relationship ID' => user.relationships.active.last&.id,
          'Partner Invited At' => user.invitations.last&.created_at&.to_date,
          'Partner Joined At' => user.partner&.created_at&.to_date,
          'Primary is PFM' => user.pfm_user&.env_initialized_on.present?,
          'Partner is PFM' =>
            user.partner&.pfm_user&.env_initialized_on.present?,
          'Primary First Product' => user.first_product,
          'Partner First Product' => user.partner&.first_product
        }
      end

      def engagement_data
        has_recurring_trans =
          if account
            Transfer
              .where(
                id:
                  Tran
                    .real
                    .credit
                    .where.not(transfer_id: nil)
                    .where(
                      account: user.accounts.not_closed,
                      occurred_at: range_start..range_end
                    )
                    .pluck(:transfer_id)
              )
              .where.not(recurring_transfer_id: nil)
              .exists?
          else
            false
          end

        has_manual_trans =
          if account
            Transfer.where(
              account: user.accounts.not_closed,
              from_type: 'Counterparty',
              status: 'sent',
              recurring_transfer_id: nil,
              processed_at:
                (generation_date - 90.days).beginning_of_day..generation_date
                  .end_of_day
            ).count >= 3
          else
            false
          end
        {
          'Primary Sessions Last 30 days (# days)' =>
            new_session_count(user: user, scope: 'month'),
          'Partner Sessions Last 30 days (# days)' =>
            new_session_count(user: user.partner, scope: 'month'),
          'Primary Sessions Last 7 Days (# days)' =>
            new_session_count(user: user, scope: 'week'),
          'Partner Sessions Last 7 Days (# days)' =>
            new_session_count(user: user.partner, scope: 'week'),
          'Has Bill Reserve' => user.bills.active.present?,
          'Has Goals' => user.goals.active.present?,
          'Has Recurring Credit Xfer' => has_recurring_trans,
          'Has 3+ Credit Onetime Xfer (90 days)' => has_manual_trans
        }
      end

      def application_data
        account_app =
          account&.account_application ||
            user.account_applications.order(:created_at).first
        {
          'Application Status' => account_app&.status,
          'Application Started At' => user.created_at&.to_date,
          'Application Submitted At' => account_app&.created_at&.to_date
        }
      end

      def account_data
        has_current_trans =
          transactions_in_range.where.not(name: 'Savings Boost').present?
        first_funded_amount =
          account&.initial_funding_transaction&.amount_in_cents
        all_real_trans = Tran.where(account: user.accounts).real

        has_dir_dep = account ? all_real_trans.direct_deposit.exists? : false
        last_dir_dep =
          account ? all_real_trans.direct_deposit.order(:occurred_at).last : nil
        total_credits =
          transactions_in_range.credit.where.not(name: 'Savings Boost')
        total_credits_without_interest = total_credits.sum(:amount_in_cents)
        total_debits = transactions_in_range.debit
        sum_of_total_debits = total_debits.sum(:amount_in_cents).abs
        card_trans =
          transactions_in_range
            .left_joins(:card_events)
            .from_card
            .not_hold
            .or(
              transactions_in_range
                .left_joins(:card_events)
                .not_hold
                .where.not(card_events: { id: nil })
            )
        card_tx_sum = card_trans.sum(:amount_in_cents).abs
        first_card_tx =
          if account
            all_real_trans.from_card.not_hold.order(:occurred_at).first
          else
            nil
          end
        debit_interchange = card_tx_sum * Kpis::DashboardData::INTERCHANGE_RATE

        avg_account_balance =
          if !account
            0
          else
            avg(
              account
                .balance_snapshots
                .where(
                  recorded_at:
                    range_start..generation_date.end_of_day.end_of_month
                )
                .pluck(:current_balance)
            )
          end

        {
          'Account Status' =>
            user.accounts.open.present? ? 'open' : account&.status,
          'Account Created At' => account&.created_at&.to_date,
          'Account Funded At' => account&.initially_funded_at&.to_date,
          'Avg (30 day) Daily Balance' =>
            cents_to_dollars_string(avg_account_balance),
          'First Funded Amount' => cents_to_dollars_string(first_funded_amount),
          'Current Balance' => cents_to_dollars_string(account_balances),
          'First Credited At' => account&.first_transaction_at&.to_date,
          'First Card Tx At' => first_card_tx&.occurred_at&.to_date,
          'Account Has DirDep' => has_dir_dep,
          'Last DirDep Date' => last_dir_dep&.occurred_at&.to_date,
          'Debits Count (30 days)' => total_debits.count,
          'Credits Count (30 days)' => total_credits.count,
          'Total Debits (30 days)' =>
            cents_to_dollars_string(sum_of_total_debits),
          'Total Credits (No Int, 30 days)' =>
            cents_to_dollars_string(total_credits_without_interest),
          'Card Tx Count (30 days)' => card_trans.count,
          'Card Tx Sum (30 days)' => cents_to_dollars_string(card_tx_sum),
          "Card Tx Interchange (#{
            Kpis::DashboardData::INTERCHANGE_RATE * 100
          }%, 30 days)" =>
            cents_to_dollars_string(debit_interchange),
          'Account Closed At' => account&.closed_at&.to_date,
          'Account Closure Reason' => account&.closure_reason
        }
      end

      def fbo_opt_in_data
        user_opted_in = user.fbo_pending_migration&.opt_in_complete? || false
        partner_opted_in =
          user.partner&.fbo_pending_migration&.opt_in_complete? || false

        {
          'FBO Opted In' => user_opted_in && partner_opted_in,
          'FBO Migration Completed' =>
            user.fbo_pending_migration&.fully_complete? || false
        }
      end

      def user_and_partner_data
        {
          'Activated Physical Cards' =>
            Card.where(user: [user, *user.partners]).physical.activated.count,
          'Push notifications enabled' => user.device_tokens.active.present?
          # 'User Card Tx Sum (30 days)' => 0,
          # 'Partner Card Tx Sum (30 days)' => 0
        }
      end

      def new_session_count(user:, scope: 'month')
        return 0 unless user
        range =
          if scope == 'month'
            [range_start, range_end]
          else
            [(generation_date - 7.days).beginning_of_day, range_end]
          end

        AnalyticsEvent
          .where(
            user: user,
            created_at: range.first..range.last,
            name: 'new-user-session'
          )
          .group('DATE(created_at)')
          .pluck('DATE(created_at)')
          .count
      end

      def account_balances
        user.accounts.map(&:last_current_balance).compact.sum
      end

      def transactions_in_range
        @transactions_in_range ||=
          if user.accounts.present?
            Tran
              .where(account: user.accounts)
              .not_hold
              .where(created_at: range_start..generation_date.end_of_day)
          else
            Tran.none
          end.real
      end
    end
  end
end
