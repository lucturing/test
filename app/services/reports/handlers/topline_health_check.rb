require 'csv'

module Reports
  module Handlers
    class ToplineHealthCheck
      include MathHelper
      include ApplicationHelper

      attr_reader :report, :row_data
      delegate :generation_date, to: :report

      def initialize(report:)
        @report = report
        @row_data = []
      end

      def data
        @row_data << ['PROGRAM METRICS', '', '', '', '', '', '', '']
        @row_data <<
          [
            'Avg Daily Media Cost',
            'Average media spend / day (over time)',
            '',
            '',
            '',
            '',
            '',
            ''
          ]
        @row_data << new_approved_accounts
        @row_data << total_deposits
        @row_data << aum
        @row_data << total_spend
        @row_data << ['INSTALLS & REG', '', '', '', '', '', '', '']
        @row_data << ['Installs', 'Total App Installs', '', '', '', '', '', '']
        @row_data << ['CPI (blended)', '', '', '', '', '', '', '']
        @row_data << account_open_rate

        @row_data << ['CAC (Accounts)', '', '', '', '', '', '', '']
        @row_data << current_open_accounts
        @row_data << fraud_account
        @row_data << ['FUNDING', '', '', '', '', '', '', '']
        @row_data << first_month_funded_rate
        @row_data << current_funding_rate
        @row_data << auto_funding_perc
        @row_data << recurring_funding_rate
        @row_data << manual_funding_rate
        @row_data << dd_funding_rate
        @row_data <<
          [
            'Estimated CAC',
            'Total Spend / Recurring Funding %',
            '',
            '',
            '',
            '',
            '',
            ''
          ]
        @row_data << ['ACCOUNT ACTIVITY', '', '', '', '', '', '', '']
        @row_data << card_activation_rate
        @row_data << over_one_hundred_balance_accounts
        @row_data << active_accounts
        @row_data << highly_active_accounts
        @row_data << swiped_rate
        @row_data << median_card_spend
        @row_data << total_card_spend
        @row_data << ['ENGAGEMENT & RETENTION', '', '', '', '', '', '', '']
        @row_data << app_engaged
        @row_data << app_highly_engaged
        @row_data << account_with_goal_rate
        @row_data << account_with_bill_rate
        @row_data << account_with_messaging_rate
        @row_data << account_retention_90_day_rate
        @row_data << account_retention_180_day_rate
      end

      def week_range
        @week_range ||= [6.days.ago.beginning_of_day, Time.current.end_of_day]
      end

      def prior_week_range
        @prior_week_range ||=
          [13.days.ago.beginning_of_day, 7.days.ago.end_of_day]
      end

      def month_range
        @month_range ||= [29.days.ago.beginning_of_day, Time.current.end_of_day]
      end

      def prior_month_range
        @prior_month_range ||=
          [59.days.ago.beginning_of_day, 30.days.ago.end_of_day]
      end

      def new_approved_accounts
        last_week_ct =
          Account.where(created_at: week_range[0]..week_range[1]).count
        prior_week_ct =
          Account.where(created_at: prior_week_range[0]..prior_week_range[1])
            .count
        last_month_ct =
          Account.where(created_at: month_range[0]..month_range[1]).count
        prior_month_ct =
          Account.where(created_at: prior_month_range[0]..prior_month_range[1])
            .count
        [
          'New Approved Accounts',
          'Total new approved accounts (over time)',
          Account.where(
            created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).count,
          last_week_ct,
          prior_week_ct,
          to_delta_perc(last_week_ct, prior_week_ct),
          last_month_ct,
          to_delta_perc(last_month_ct, prior_month_ct)
        ]
      end

      def total_deposits
        yesterday =
          Tran.real.not_hold.credit.where(
            occurred_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).sum(:amount_in_cents)
        last_week =
          Tran.real.not_hold.credit.where(
            occurred_at: week_range[0]..week_range[1]
          ).sum(:amount_in_cents)
        prior_week =
          Tran.real.not_hold.credit.where(
            occurred_at: prior_week_range[0]..prior_week_range[1]
          ).sum(:amount_in_cents)
        last_month =
          Tran.real.not_hold.credit.where(
            occurred_at: month_range[0]..month_range[1]
          ).sum(:amount_in_cents)
        prior_month =
          Tran.real.not_hold.credit.where(
            occurred_at: prior_month_range[0]..prior_month_range[1]
          ).sum(:amount_in_cents)
        [
          'Total Deposits $',
          'gross amount',
          cents_to_dollars_string(yesterday),
          cents_to_dollars_string(last_week),
          cents_to_dollars_string(prior_week),
          to_delta_perc(last_week, prior_week),
          cents_to_dollars_string(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def aum
        yesterday =
          BalanceSnapshot.where(recorded_at: 1.day.ago.beginning_of_day)
            .for_accounts.sum(:available_balance)
        last_week =
          BalanceSnapshot.where(recorded_at: week_range[1].beginning_of_day)
            .for_accounts.sum(:available_balance)
        prior_week =
          BalanceSnapshot.where(
            recorded_at: prior_week_range[1].beginning_of_day
          ).for_accounts.sum(:available_balance)
        last_month =
          BalanceSnapshot.where(recorded_at: month_range[1].beginning_of_day)
            .for_accounts.sum(:available_balance)
        prior_month =
          BalanceSnapshot.where(
            recorded_at: prior_month_range[1].beginning_of_day
          ).for_accounts.sum(:available_balance)
        [
          'AUM',
          'Total assets under management',
          cents_to_dollars_string(yesterday),
          cents_to_dollars_string(last_week),
          cents_to_dollars_string(prior_week),
          to_delta_perc(last_week, prior_week),
          cents_to_dollars_string(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def total_spend
        yesterday =
          Tran.real.not_hold.debit.where(
            occurred_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).sum(:amount_in_cents).abs
        last_week =
          Tran.real.not_hold.debit.where(
            occurred_at: week_range[0]..week_range[1]
          ).sum(:amount_in_cents).abs
        prior_week =
          Tran.real.not_hold.debit.where(
            occurred_at: prior_week_range[0]..prior_week_range[1]
          ).sum(:amount_in_cents).abs
        last_month =
          Tran.real.not_hold.debit.where(
            occurred_at: month_range[0]..month_range[1]
          ).sum(:amount_in_cents).abs
        prior_month =
          Tran.real.not_hold.debit.where(
            occurred_at: prior_month_range[0]..prior_month_range[1]
          ).sum(:amount_in_cents).abs
        [
          'Total Spend $',
          'gross amount',
          cents_to_dollars_string(yesterday),
          cents_to_dollars_string(last_week),
          cents_to_dollars_string(prior_week),
          to_delta_perc(last_week, prior_week),
          cents_to_dollars_string(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def total_card_spend
        yesterday =
          Tran.real.not_hold.from_card.where(
            occurred_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).sum(:amount_in_cents).abs
        last_week =
          Tran.real.not_hold.from_card.where(
            occurred_at: week_range[0]..week_range[1]
          ).sum(:amount_in_cents).abs
        prior_week =
          Tran.real.not_hold.from_card.where(
            occurred_at: prior_week_range[0]..prior_week_range[1]
          ).sum(:amount_in_cents).abs
        last_month =
          Tran.real.not_hold.from_card.where(
            occurred_at: month_range[0]..month_range[1]
          ).sum(:amount_in_cents).abs
        prior_month =
          Tran.real.not_hold.from_card.where(
            occurred_at: prior_month_range[0]..prior_month_range[1]
          ).sum(:amount_in_cents).abs
        [
          'Total Card Spend $',
          'gross amount',
          cents_to_dollars_string(yesterday),
          cents_to_dollars_string(last_week),
          cents_to_dollars_string(prior_week),
          to_delta_perc(last_week, prior_week),
          cents_to_dollars_string(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def current_open_accounts
        yesterday = Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        last_week = Account.where('created_at <= ?', week_range[1]).count
        prior_week = Account.where('created_at <= ?', prior_week_range[1]).count
        last_month = Account.where('created_at <= ?', month_range[1]).count
        prior_month =
          Account.where('created_at <= ?', prior_month_range[1]).count
        [
          'Current Open Accounts',
          'Currently Open Approved Accounts (as of last day of range)',
          yesterday,
          last_week,
          prior_week,
          to_delta_perc(last_week, prior_week),
          last_month,
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_open_rate
        open_yesterday =
          Account.where(
            created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).count
        started_yesterday =
          User.where(
            user_type: 'primary',
            created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).count
        open_last_week =
          Account.where(created_at: week_range[0]..week_range[1]).count
        started_last_week =
          User.where(
            user_type: 'primary', created_at: week_range[0]..week_range[1]
          ).count
        open_prior_week =
          Account.where(created_at: prior_week_range[0]..prior_week_range[1])
            .count
        started_prior_week =
          User.where(
            user_type: 'primary',
            created_at: prior_week_range[0]..prior_week_range[1]
          ).count
        open_last_month =
          Account.where(created_at: month_range[0]..month_range[1]).count
        started_last_month =
          User.where(
            user_type: 'primary', created_at: month_range[0]..month_range[1]
          ).count
        open_prior_month =
          Account.where(created_at: prior_month_range[0]..prior_month_range[1])
            .count
        started_prior_month =
          User.where(
            user_type: 'primary',
            created_at: prior_month_range[0]..prior_month_range[1]
          ).count

        yday = open_yesterday.to_f / started_yesterday
        last_week = open_last_week.to_f / started_last_week
        prior_week = open_prior_week.to_f / started_prior_week
        last_month = open_last_month.to_f / started_last_month
        prior_month = open_yesterday.to_f / started_yesterday
        [
          'End to End Account Open Rate',
          'New Accounts Approved/New Registrations Started',
          to_perc(yday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def fraud_account
        yesterday =
          Account.where(closed_for_fraud: true).where(
            'closed_at <= ?',
            1.day.ago.end_of_day
          ).count
        last_week =
          Account.where(closed_for_fraud: true).where(
            'closed_at <= ?',
            week_range[1]
          ).count
        prior_week =
          Account.where(closed_for_fraud: true).where(
            'closed_at <= ?',
            prior_week_range[1]
          ).count
        last_month =
          Account.where(closed_for_fraud: true).where(
            'closed_at <= ?',
            month_range[1]
          ).count
        prior_month =
          Account.where(closed_for_fraud: true).where(
            'closed_at <= ?',
            prior_month_range[1]
          ).count
        [
          'Accounts Closed for Fraud',
          'gross # of accounts close for fraud to date',
          yesterday,
          last_week,
          prior_week,
          to_delta_perc(last_week, prior_week),
          last_month,
          to_delta_perc(last_month, prior_month)
        ]
      end

      def first_month_funded_rate
        yesterday_accounts =
          Account.where(
            created_at: 30.days.ago.beginning_of_day..1.day.ago.end_of_day
          )
        yesterday =
          yesterday_accounts.where(
            'initially_funded_at <= ?',
            1.day.ago.end_of_day
          ).count.to_f / yesterday_accounts.count

        last_week_accounts =
          Account.where(created_at: week_range[0]..week_range[1])
        last_week =
          last_week_accounts.where(
            'initially_funded_at <= ?',
            1.day.ago.end_of_day
          ).count.to_f / last_week_accounts.count

        prior_week_accounts =
          Account.where(created_at: prior_week_range[0]..prior_week_range[1])
        prior_week =
          prior_week_accounts.where(
            'initially_funded_at <= ?',
            1.day.ago.end_of_day
          ).count.to_f / prior_week_accounts.count
        last_month_accounts =
          Account.where(created_at: month_range[0]..month_range[1])
        last_month =
          last_month_accounts.where(
            'initially_funded_at <= ?',
            1.day.ago.end_of_day
          ).count.to_f / last_month_accounts.count

        prior_month_accounts =
          Account.where(created_at: prior_month_range[0]..prior_month_range[1])
        prior_month =
          prior_month_accounts.where(
            'initially_funded_at <= ?',
            1.day.ago.end_of_day
          ).count.to_f / prior_month_accounts.count

        [
          'First Month Funded Rate',
          'initially funded within 30d of Acct open / current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def current_funding_rate
        yesterday_account_balances =
          BalanceSnapshot.for_accounts.where(
            recorded_at: 1.day.ago.beginning_of_day
          )
        funded_ct =
          yesterday_account_balances.where('current_balance > 0').distinct(
            :obj_id
          ).pluck(:obj_id).count
        ct = yesterday_account_balances.distinct(:obj_id).pluck(:obj_id).count
        yesterday = funded_ct.to_f / ct

        last_week_account_balances =
          BalanceSnapshot.for_accounts.where(
            recorded_at: week_range[0]..week_range[1]
          )
        funded_ct =
          last_week_account_balances.where('current_balance > 0').distinct(
            :obj_id
          ).pluck(:obj_id).count
        ct = last_week_account_balances.distinct(:obj_id).pluck(:obj_id).count
        last_week = funded_ct.to_f / ct

        prior_week_account_balances =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          )
        funded_ct =
          prior_week_account_balances.where('current_balance > 0').distinct(
            :obj_id
          ).pluck(:obj_id).count
        ct = prior_week_account_balances.distinct(:obj_id).pluck(:obj_id).count
        prior_week = funded_ct.to_f / ct

        last_month_account_balances =
          BalanceSnapshot.for_accounts.where(
            recorded_at: month_range[0]..month_range[1]
          )
        funded_ct =
          last_month_account_balances.where('current_balance > 0').distinct(
            :obj_id
          ).pluck(:obj_id).count
        ct = last_month_account_balances.distinct(:obj_id).pluck(:obj_id).count
        last_month = funded_ct.to_f / ct

        prior_month_account_balances =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          )
        funded_ct =
          prior_month_account_balances.where('current_balance > 0').distinct(
            :obj_id
          ).pluck(:obj_id).count
        ct = prior_month_account_balances.distinct(:obj_id).pluck(:obj_id).count
        prior_month = funded_ct.to_f / ct

        [
          'Current Funding Rate',
          'Currently funded accounts / Currently Open Accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def auto_funding_perc
        # yesterday
        account_ids =
          Tran.where('trans.amount_in_cents > 0').real.where.not(
            transfer_id: nil
          ).where(
            occurred_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).joins(:transfer).where(
            'transfers.recurring_transfer_id IS NOT NULL'
          ).pluck(:account_id).uniq
        account_ids +=
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: 91.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys
        account_ids +=
          Tran.where(
            direct_deposit: true,
            occurred_at: 31.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).distinct(:account_id).pluck(:account_id)
        total_account_ct = Account.where(id: account_ids.flatten).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).where('current_balance > 0').distinct(:obj_id).count
        yesterday = total_account_ct.to_f / funded_ct

        # last_week
        account_ids =
          Tran.where('trans.amount_in_cents > 0').real.where.not(
            transfer_id: nil
          ).where(occurred_at: (week_range[0] - 30.days)..week_range[1]).joins(
            :transfer
          ).where('transfers.recurring_transfer_id IS NOT NULL').pluck(
            :account_id
          ).uniq
        account_ids +=
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(occurred_at: (week_range[0] - 90.days)..week_range[1])
            .includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys
        account_ids +=
          Tran.where(
            direct_deposit: true,
            occurred_at: (week_range[0] - 30.days)..week_range[1]
          ).distinct(:account_id).pluck(:account_id)
        total_account_ct = Account.where(id: account_ids.flatten).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: (week_range[0] - 30.days)..week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_week = total_account_ct.to_f / funded_ct

        # prior_week
        account_ids =
          Tran.where('trans.amount_in_cents > 0').real.where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_week_range[0] - 30.days)..prior_week_range[1]
          ).joins(:transfer).where(
            'transfers.recurring_transfer_id IS NOT NULL'
          ).pluck(:account_id).uniq
        account_ids +=
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_week_range[0] - 90.days)..prior_week_range[1]
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys
        account_ids +=
          Tran.where(
            direct_deposit: true,
            occurred_at: (prior_week_range[0] - 30.days)..prior_week_range[1]
          ).distinct(:account_id).pluck(:account_id)
        total_account_ct = Account.where(id: account_ids.flatten).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: (prior_week_range[0] - 30.days)..prior_week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_week = total_account_ct.to_f / funded_ct

        # last_month
        account_ids =
          Tran.where('trans.amount_in_cents > 0').real.where.not(
            transfer_id: nil
          ).where(occurred_at: (month_range[0] - 30.days)..month_range[1])
            .joins(:transfer).where(
            'transfers.recurring_transfer_id IS NOT NULL'
          ).pluck(:account_id).uniq
        account_ids +=
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(occurred_at: (month_range[0] - 90.days)..month_range[1])
            .includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys
        account_ids +=
          Tran.where(
            direct_deposit: true,
            occurred_at: (month_range[0] - 30.days)..month_range[1]
          ).distinct(:account_id).pluck(:account_id)
        total_account_ct = Account.where(id: account_ids.flatten).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: (month_range[0] - 30.days)..month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_month = total_account_ct.to_f / funded_ct

        # prior_month
        account_ids =
          Tran.where('trans.amount_in_cents > 0').real.where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_month_range[0] - 30.days)..prior_month_range[1]
          ).joins(:transfer).where(
            'transfers.recurring_transfer_id IS NOT NULL'
          ).pluck(:account_id).uniq
        account_ids +=
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_month_range[0] - 90.days)..prior_month_range[1]
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys
        account_ids +=
          Tran.where(
            direct_deposit: true,
            occurred_at: (prior_month_range[0] - 30.days)..prior_month_range[1]
          ).distinct(:account_id).pluck(:account_id)
        total_account_ct = Account.where(id: account_ids.flatten).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: (prior_month_range[0] - 30.days)..prior_month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_month = total_account_ct.to_f / funded_ct

        [
          'Auto Funding Rate',
          '% of accounts users w/ recurring transfer or 3+ manual transfers or dirdep within last 30d',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def recurring_funding_rate
        ct =
          Transfer.where(
            id:
              Tran.real.credit.where.not(transfer_id: nil).where(
                occurred_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
              ).distinct(:account_id).pluck(:transfer_id)
          ).where.not(recurring_transfer_id: nil).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).where('current_balance > 0').distinct(:obj_id).count
        yesterday = ct.to_f / funded_ct

        ct =
          Transfer.where(
            id:
              Tran.real.credit.where.not(transfer_id: nil).where(
                occurred_at: (week_range[0] - 30.days)..week_range[1]
              ).distinct(:account_id).pluck(:transfer_id)
          ).where.not(recurring_transfer_id: nil).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: week_range[0]..week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_week = ct.to_f / funded_ct
        ct =
          Transfer.where(
            id:
              Tran.real.credit.where.not(transfer_id: nil).where(
                occurred_at:
                  (prior_week_range[0] - 30.days)..prior_week_range[1]
              ).distinct(:account_id).pluck(:transfer_id)
          ).where.not(recurring_transfer_id: nil).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_week = ct.to_f / funded_ct
        ct =
          Transfer.where(
            id:
              Tran.real.credit.where.not(transfer_id: nil).where(
                occurred_at: (month_range[0] - 30.days)..month_range[1]
              ).distinct(:account_id).pluck(:transfer_id)
          ).where.not(recurring_transfer_id: nil).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: month_range[0]..month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_month = ct.to_f / funded_ct
        ct =
          Transfer.where(
            id:
              Tran.real.credit.where.not(transfer_id: nil).where(
                occurred_at:
                  (prior_month_range[0] - 30.days)..prior_month_range[1]
              ).distinct(:account_id).pluck(:transfer_id)
          ).where.not(recurring_transfer_id: nil).count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_month = ct.to_f / funded_ct
        [
          'Recurring Funding %',
          '% of current funded users w/auto recurring funding transfer within past 30d (non DD)',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def manual_funding_rate
        ct =
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: 91.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys.count

        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).where('current_balance > 0').distinct(:obj_id).count
        yesterday = ct.to_f / funded_ct

        ct =
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(occurred_at: (week_range[0] - 90.days)..week_range[1])
            .includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys.count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: week_range[0]..week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_week = ct.to_f / funded_ct
        ct =
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_week_range[0] - 90.days)..prior_week_range[1]
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys.count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_week = ct.to_f / funded_ct
        ct =
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(occurred_at: (month_range[0] - 90.days)..month_range[1])
            .includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys.count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: month_range[0]..month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        last_month = ct.to_f / funded_ct
        ct =
          Tran.real.where('trans.amount_in_cents > 0').where.not(
            transfer_id: nil
          ).where(
            occurred_at: (prior_month_range[0] - 90.days)..prior_month_range[1]
          ).includes(:transfer).where(transfer: { recurring_transfer_id: nil })
            .pluck(:account_id).group_by(&:itself).select do |_, coll|
            coll.length > 2
          end.keys.count
        funded_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        prior_month = ct.to_f / funded_ct
        [
          'Manual Funding %',
          '% of current funded accounts w/3 or > manual funding transfers in past 90 days',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def dd_funding_rate
        yesterday_dd_account_ids =
          Tran.where(
            direct_deposit: true,
            occurred_at: 31.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).distinct(:account_id).pluck(:account_id).count
        yesterday_funded_account_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: 1.day.ago.beginning_of_day
          ).where('current_balance > 0').distinct(:obj_id).pluck(:obj_id).count
        yesterday = yesterday_dd_account_ids.to_f / yesterday_funded_account_ct

        last_week_dd_account_ids =
          Tran.where(
            direct_deposit: true,
            occurred_at: (week_range[0] - 30.days)..week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        last_week_funded_account_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: week_range[0]..week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).pluck(:obj_id).count
        last_week = last_week_dd_account_ids.to_f / last_week_funded_account_ct

        prior_week_dd_account_ids =
          Tran.where(
            direct_deposit: true,
            occurred_at: (prior_week_range[0] - 30.days)..prior_week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        prior_week_funded_account_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).pluck(:obj_id).count
        prior_week =
          prior_week_dd_account_ids.to_f / prior_week_funded_account_ct

        last_month_dd_account_ids =
          Tran.where(
            direct_deposit: true,
            occurred_at: (month_range[0] - 30.days)..month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        last_month_funded_account_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: month_range[0]..month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).pluck(:obj_id).count
        last_month =
          last_month_dd_account_ids.to_f / last_month_funded_account_ct

        prior_month_dd_account_ids =
          Tran.where(
            direct_deposit: true,
            occurred_at: (prior_month_range[0] - 30.days)..prior_month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        prior_month_funded_account_ct =
          BalanceSnapshot.for_accounts.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).pluck(:obj_id).count
        prior_month =
          prior_month_dd_account_ids.to_f / prior_month_funded_account_ct
        [
          'DD Funding %',
          'Accounts w/ DD (past 30d) / current funded accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      # needs computed on a per account basis. TODO
      def card_activation_rate
        [
          'Card Activation Rate',
          'Accounts w/1 or more Cards Activated / Accounts funded',
          '-',
          '-',
          '-',
          '-',
          '-',
          '-'
        ]
      end

      def over_one_hundred_balance_accounts
        funded_accounts =
          BalanceSnapshot.where(recorded_at: 1.day.ago.beginning_of_day).where(
            'current_balance > 0'
          ).distinct(:obj_id).count
        over_100 =
          BalanceSnapshot.where(recorded_at: 1.day.ago.beginning_of_day).where(
            'current_balance > 10000'
          ).distinct(:obj_id).count
        yesterday = over_100.to_f / funded_accounts.to_f

        funded_accounts =
          BalanceSnapshot.where(recorded_at: week_range[0]..week_range[1])
            .where('current_balance > 0').distinct(:obj_id).count
        over_100 =
          BalanceSnapshot.where(recorded_at: week_range[0]..week_range[1])
            .where('current_balance > 10000').distinct(:obj_id).count
        last_week = over_100.to_f / funded_accounts.to_f

        funded_accounts =
          BalanceSnapshot.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        over_100 =
          BalanceSnapshot.where(
            recorded_at: prior_week_range[0]..prior_week_range[1]
          ).where('current_balance > 10000').distinct(:obj_id).count
        prior_week = over_100.to_f / funded_accounts.to_f

        funded_accounts =
          BalanceSnapshot.where(recorded_at: month_range[0]..month_range[1])
            .where('current_balance > 0').distinct(:obj_id).count
        over_100 =
          BalanceSnapshot.where(recorded_at: month_range[0]..month_range[1])
            .where('current_balance > 10000').distinct(:obj_id).count
        last_month = over_100.to_f / funded_accounts.to_f

        funded_accounts =
          BalanceSnapshot.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          ).where('current_balance > 0').distinct(:obj_id).count
        over_100 =
          BalanceSnapshot.where(
            recorded_at: prior_month_range[0]..prior_month_range[1]
          ).where('current_balance > 10000').distinct(:obj_id).count
        prior_month = over_100.to_f / funded_accounts.to_f

        [
          '$100 balances (as % of funded)',
          'Accounts w/ $100 or > / Current funded accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def active_accounts
        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', 1.day.ago.end_of_day)
            .count
        yesterday = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: week_range[0]..week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', week_range[1]).count
        last_week = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: prior_week_range[0]..prior_week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', prior_week_range[1]).count
        prior_week = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: month_range[0]..month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', month_range[1]).count
        last_month = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: prior_month_range[0]..prior_month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', prior_month_range[1])
            .count
        prior_month = base.to_f / account_count

        [
          '% Active',
          'Active Accounts / Current Open Accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def highly_active_accounts
        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', 1.day.ago.end_of_day)
            .count
        yesterday = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: week_range[0]..week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', week_range[1]).count
        last_week = base.to_f / account_count
        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: prior_week_range[0]..prior_week_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', prior_week_range[1]).count
        prior_week = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: month_range[0]..month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', month_range[1]).count
        last_month = base.to_f / account_count

        base =
          Tran.where.not('name ilike ?', '%savings boost%').where(
            occurred_at: prior_month_range[0]..prior_month_range[1]
          ).distinct(:account_id).pluck(:account_id).count
        account_count =
          Account.not_closed.where('created_at <= ?', prior_month_range[1])
            .count
        prior_month = base.to_f / account_count

        [
          '% Highly Active (7d)',
          'Highly Active Accounts / Current Open Accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def swiped_rate
        accounts_with_swipe =
          Tran.where(
            occurred_at: 8.days.ago.beginning_of_day..1.day.ago.end_of_day,
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        accounts_with_cards =
          Tran.where('occurred_at < ?', 1.day.ago.end_of_day).where(
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        yesterday = accounts_with_swipe.to_f / accounts_with_cards

        accounts_with_swipe =
          Tran.where(
            occurred_at: (week_range[0] - 7.days)..week_range[0],
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        accounts_with_cards =
          Tran.where('occurred_at < ?', week_range[0]).where(
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        last_week = accounts_with_swipe.to_f / accounts_with_cards

        accounts_with_swipe =
          Tran.where(
            occurred_at: (prior_week_range[0] - 7.days)..prior_week_range[0],
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        accounts_with_cards =
          Tran.where('occurred_at < ?', prior_week_range[0]).where(
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        prior_week = accounts_with_swipe.to_f / accounts_with_cards

        accounts_with_swipe =
          Tran.where(
            occurred_at: (month_range[0] - 7.days)..month_range[0],
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        accounts_with_cards =
          Tran.where('occurred_at < ?', month_range[0]).where(
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        last_month = accounts_with_swipe.to_f / accounts_with_cards

        accounts_with_swipe =
          Tran.where(
            occurred_at: (prior_month_range[0] - 7.days)..prior_month_range[0],
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        accounts_with_cards =
          Tran.where('occurred_at < ?', prior_month_range[0]).where(
            type_source: 'card'
          ).distinct(:account_id).pluck(:account_id).count
        prior_month = accounts_with_swipe.to_f / accounts_with_cards

        [
          '% Swiped (7 day)',
          'Accounts w/1 or more swipes in last 7 d / Total current open accounts w/ card transactions ever',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def median_card_spend
        query =
          "WITH account_medians AS (SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY amount_in_cents) as median FROM trans t WHERE t.type_source = 'card' and t.tp_type != 'hold' and occurred_at >= ? and occurred_at <= ? GROUP BY t.account_id) SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY median) FROM account_medians;"

        yesterday =
          Tran.connection.execute(
            Tran.sanitize_sql_array(
              [query, 31.days.ago.beginning_of_day, 1.day.ago.end_of_day]
            )
          ).values.first.first || 0
        last_week =
          Tran.connection.execute(
            Tran.sanitize_sql_array(
              [query, week_range[0] - 7.days, week_range[1]]
            )
          ).values.first.first || 0
        prior_week =
          Tran.connection.execute(
            Tran.sanitize_sql_array(
              [query, prior_week_range[0] - 7.days, prior_week_range[1]]
            )
          ).values.first.first || 0
        last_month =
          Tran.connection.execute(
            Tran.sanitize_sql_array(
              [query, month_range[0] - 7.days, month_range[1]]
            )
          ).values.first.first || 0
        prior_month =
          Tran.connection.execute(
            Tran.sanitize_sql_array(
              [query, prior_month_range[0] - 7.days, prior_month_range[1]]
            )
          ).values.first.first || 0
        [
          'Median Card Spend (30d)',
          'Median spend per active over past 30d',
          yesterday * -1,
          last_week * -1,
          prior_week * -1,
          to_delta_perc(last_week, prior_week),
          last_month * -1,
          to_delta_perc(last_month, prior_month)
        ]
      end

      def app_engaged
        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: 31.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        yesterday = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (week_range[0] - 30.days)..week_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open = Account.where('created_at <= ?', week_range[1]).count
        last_week = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (prior_week_range[0] - 30.days)..prior_week_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_week_range[1]).count
        prior_week = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (month_range[0] - 30.days)..month_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open = Account.where('created_at <= ?', month_range[1]).count
        last_month = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (prior_month_range[0] - 30.days)..prior_month_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_month_range[1]).count
        prior_month = account_sessions.to_f / accounts_open

        [
          '% App Engaged',
          'Accounts engaged (defined as app open w/in 30 days) / current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def app_highly_engaged
        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: 8.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        yesterday = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (week_range[0] - 7.days)..week_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open = Account.where('created_at <= ?', week_range[1]).count
        last_week = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (prior_week_range[0] - 7.days)..prior_week_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_week_range[1]).count
        prior_week = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (month_range[0] - 7.days)..month_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open = Account.where('created_at <= ?', month_range[1]).count
        last_month = account_sessions.to_f / accounts_open

        account_sessions =
          AnalyticsEvent.where(
            name: 'new-user-session',
            created_at: (prior_month_range[0] - 7.days)..prior_month_range[1]
          ).joins(user: :accounts).distinct('accounts.id').pluck('accounts.id')
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_month_range[1]).count
        prior_month = account_sessions.to_f / accounts_open

        [
          '% App Highly Engaged',
          'Accounts engaged (defined as app open w/in 7 days) / current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_with_goal_rate
        trans_account_ids =
          Tran.where(
            occurred_at: 91.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).where.not(goal_id: nil).distinct(:account_id).pluck(:account_id)
            .count
        accounts_open =
          Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        yesterday = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(occurred_at: (week_range[0] - 90.days)..week_range[1])
            .where.not(goal_id: nil).distinct(:account_id).pluck(:account_id)
            .count
        accounts_open = Account.where('created_at <= ?', week_range[1]).count
        last_week = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(
            occurred_at: (prior_week_range[0] - 90.days)..prior_week_range[1]
          ).where.not(goal_id: nil).distinct(:account_id).pluck(:account_id)
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_week_range[1]).count
        prior_week = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(occurred_at: (month_range[0] - 90.days)..month_range[1])
            .where.not(goal_id: nil).distinct(:account_id).pluck(:account_id)
            .count
        accounts_open = Account.where('created_at <= ?', month_range[1]).count
        last_month = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(
            occurred_at: (prior_month_range[0] - 90.days)..prior_month_range[1]
          ).where.not(goal_id: nil).distinct(:account_id).pluck(:account_id)
            .count
        accounts_open =
          Account.where('created_at <= ?', prior_month_range[1]).count
        prior_month = trans_account_ids.to_f / accounts_open
        [
          '% of accounts w/ active goal (90d)',
          'Accounts w/ goal funded in past 90d / current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_with_bill_rate
        trans_account_ids =
          Tran.where(
            occurred_at: 91.days.ago.beginning_of_day..1.day.ago.end_of_day
          ).where.not(bill_payment_id: nil).distinct(:account_id).pluck(
            :account_id
          ).count
        accounts_open =
          Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        yesterday = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(occurred_at: (week_range[0] - 90.days)..week_range[1])
            .where.not(bill_payment_id: nil).distinct(:account_id).pluck(
            :account_id
          ).count
        accounts_open = Account.where('created_at <= ?', week_range[1]).count
        last_week = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(
            occurred_at: (prior_week_range[0] - 90.days)..prior_week_range[1]
          ).where.not(bill_payment_id: nil).distinct(:account_id).pluck(
            :account_id
          ).count
        accounts_open =
          Account.where('created_at <= ?', prior_week_range[1]).count
        prior_week = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(occurred_at: (month_range[0] - 90.days)..month_range[1])
            .where.not(bill_payment_id: nil).distinct(:account_id).pluck(
            :account_id
          ).count
        accounts_open = Account.where('created_at <= ?', month_range[1]).count
        last_month = trans_account_ids.to_f / accounts_open

        trans_account_ids =
          Tran.where(
            occurred_at: (prior_month_range[0] - 90.days)..prior_month_range[1]
          ).where.not(bill_payment_id: nil).distinct(:account_id).pluck(
            :account_id
          ).count
        accounts_open =
          Account.where('created_at <= ?', prior_month_range[1]).count
        prior_month = trans_account_ids.to_f / accounts_open
        [
          '% of accounts w/ bill set up',
          'Accounts w/ 1+ transactions associated to a bill payment / current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_with_messaging_rate
        account_ids =
          AccountOwnership.where(
            user_id:
              UserConversation.where(
                conversation_id:
                  Conversation.where(
                    updated_at:
                      31.days.ago.beginning_of_day..1.day.ago.end_of_day
                  ).where(helpdesk: false).where.not(source_type: nil).pluck(
                    :id
                  )
              ).pluck(:user_id)
          ).distinct(:account_id).count
        accounts_open =
          Account.where('created_at <= ?', 1.day.ago.end_of_day).count
        yesterday = account_ids.to_f / accounts_open

        account_ids =
          AccountOwnership.where(
            user_id:
              UserConversation.where(
                conversation_id:
                  Conversation.where(
                    updated_at: (week_range[0] - 30.days)..week_range[1]
                  ).where(helpdesk: false).where.not(source_type: nil).pluck(
                    :id
                  )
              ).pluck(:user_id)
          ).distinct(:account_id).count
        accounts_open = Account.where('created_at <= ?', week_range[1]).count
        last_week = account_ids.to_f / accounts_open

        account_ids =
          AccountOwnership.where(
            user_id:
              UserConversation.where(
                conversation_id:
                  Conversation.where(
                    updated_at:
                      (prior_week_range[0] - 30.days)..prior_week_range[1]
                  ).where(helpdesk: false).where.not(source_type: nil).pluck(
                    :id
                  )
              ).pluck(:user_id)
          ).distinct(:account_id).count
        accounts_open =
          Account.where('created_at <= ?', prior_week_range[1]).count
        prior_week = account_ids.to_f / accounts_open

        account_ids =
          AccountOwnership.where(
            user_id:
              UserConversation.where(
                conversation_id:
                  Conversation.where(
                    updated_at: (month_range[0] - 30.days)..month_range[1]
                  ).where(helpdesk: false).where.not(source_type: nil).pluck(
                    :id
                  )
              ).pluck(:user_id)
          ).distinct(:account_id).count
        accounts_open = Account.where('created_at <= ?', month_range[1]).count
        last_month = account_ids.to_f / accounts_open

        account_ids =
          AccountOwnership.where(
            user_id:
              UserConversation.where(
                conversation_id:
                  Conversation.where(
                    updated_at:
                      (prior_month_range[0] - 30.days)..prior_month_range[1]
                  ).where(helpdesk: false).where.not(source_type: nil).pluck(
                    :id
                  )
              ).pluck(:user_id)
          ).distinct(:account_id).count
        accounts_open =
          Account.where('created_at <= ?', prior_month_range[1]).count
        prior_month = account_ids.to_f / accounts_open
        [
          '% of accounts w/ active messaging (30d)',
          'Accounts w/ 1+ comments (non helpdesk comments) sent to partner (30d)/ current open accounts',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_retention_90_day_rate
        accounts_opened = Account.where('created_at <= ?', 90.days.ago)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        yesterday = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', week_range[0] - 90.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        last_week = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', prior_week_range[0] - 90.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        prior_week = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', month_range[0] - 90.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        last_month = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', prior_month_range[0] - 90.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        prior_month = still_open_ct.to_f / accounts_opened.count

        [
          'Account Retention (90d)',
          '% of accounts still open after 90days',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end

      def account_retention_180_day_rate
        accounts_opened = Account.where('created_at <= ?', 180.days.ago)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        yesterday = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', week_range[0] - 180.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        last_week = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', prior_week_range[0] - 180.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        prior_week = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', month_range[0] - 180.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        last_month = still_open_ct.to_f / accounts_opened.count

        accounts_opened =
          Account.where('created_at <= ?', prior_month_range[0] - 180.days)
        still_open_ct = accounts_opened.where(closed_at: nil).count
        prior_month = still_open_ct.to_f / accounts_opened.count

        [
          'Account Retention (180d)',
          '% of accounts still open after 180days',
          to_perc(yesterday),
          to_perc(last_week),
          to_perc(prior_week),
          to_delta_perc(last_week, prior_week),
          to_perc(last_month),
          to_delta_perc(last_month, prior_month)
        ]
      end
    end
  end
end
