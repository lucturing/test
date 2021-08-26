require 'csv'

module Reports
  module Handlers
    class FraudResearch
      include MathHelper
      include ApplicationHelper
      attr_reader :report
      delegate :generation_date, to: :report

      def initialize(report:)
        @report = report
      end

      def csv_data
        return @data if @data
        @data = [headers]
        Account.order(:id).map { |account| @data << row_data(account) }
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << headers.to_csv
          Account.order(:id).map { |account| f << row_data(account).to_csv }
        end
      end

      def row_data(account)
        current_range_start = generation_date.beginning_of_month
        month_ago_range_start = generation_date.beginning_of_month - 1.month
        two_month_ago_range_start = generation_date.beginning_of_month - 2.month

        data = []
        data << account.id
        data << account.created_at.to_date.iso8601
        data << account.closed_at&.to_date&.iso8601

        # current balance
        data << cents_to_dollars(account.last_current_balance)

        # current month avg bal
        snaps =
          account.balance_snapshots.where(
            recorded_at: current_range_start..current_range_start.end_of_month
          )
        if snaps.present?
          data <<
            cents_to_dollars(snaps.sum(:current_balance).to_f / snaps.count)
        else
          data << 0
        end

        # last month avg bal
        snaps =
          account.balance_snapshots.where(
            recorded_at:
              month_ago_range_start..month_ago_range_start.end_of_month
          )
        if snaps.present?
          data <<
            cents_to_dollars(snaps.sum(:current_balance).to_f / snaps.count)
        else
          data << 0
        end

        # 2 months ago avg bal
        snaps =
          account.balance_snapshots.where(
            recorded_at:
              two_month_ago_range_start..two_month_ago_range_start.end_of_month
          )
        if snaps.present?
          data <<
            cents_to_dollars(snaps.sum(:current_balance).to_f / snaps.count)
        else
          data << 0
        end

        # current month ACH
        ach =
          Transfer.where(
            account: account,
            processed_at: current_range_start..current_range_start.end_of_month,
            provider: 'ach',
            from_type: 'Counterparty',
            status: 'sent'
          )
        data << ach.count
        data << cents_to_dollars(ach.sum(:amount_in_cents))

        # current month non-ach
        txs =
          account
            .trans
            .real
            .where(
              occurred_at:
                current_range_start..current_range_start.end_of_month,
              transfer_id: nil
            )
            .credit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents))

        # last month ACH
        ach =
          Transfer.where(
            account: account,
            processed_at:
              month_ago_range_start..month_ago_range_start.end_of_month,
            provider: 'ach',
            from_type: 'Counterparty',
            status: 'sent'
          )
        data << ach.count
        data << cents_to_dollars(ach.sum(:amount_in_cents))

        # last month non-ach
        txs =
          account
            .trans
            .real
            .where(
              occurred_at:
                month_ago_range_start..month_ago_range_start.end_of_month,
              transfer_id: nil
            )
            .credit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents))

        # 2 months ago ACH
        ach =
          Transfer.where(
            account: account,
            processed_at:
              two_month_ago_range_start..two_month_ago_range_start.end_of_month,
            provider: 'ach',
            from_type: 'Counterparty',
            status: 'sent'
          )
        data << ach.count
        data << cents_to_dollars(ach.sum(:amount_in_cents))

        # last month non-ach
        txs =
          account
            .trans
            .real
            .where(
              occurred_at:
                two_month_ago_range_start..two_month_ago_range_start
                  .end_of_month,
              transfer_id: nil
            )
            .credit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents))

        # current month debit card
        txs =
          account
            .trans
            .real
            .where(
              occurred_at: current_range_start..current_range_start.end_of_month
            )
            .from_card
            .debit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents).abs)

        # last month debit card
        txs =
          account
            .trans
            .real
            .where(
              occurred_at:
                month_ago_range_start..month_ago_range_start.end_of_month
            )
            .from_card
            .debit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents).abs)

        # two month ago debit card
        txs =
          account
            .trans
            .real
            .where(
              occurred_at:
                two_month_ago_range_start..two_month_ago_range_start
                  .end_of_month
            )
            .from_card
            .debit
        data << txs.count
        data << cents_to_dollars(txs.sum(:amount_in_cents).abs)
      end

      def headers
        [
          'Zeta ID',
          'Date Opened',
          'Date Closed',
          'Current Balance',
          'Current Month Average Balance',
          'Last Month Average Balance',
          'Two Months Ago Average Balance',
          'Current Month ACH deposit count',
          'Current Month ACH deposit total',
          'Current month Non-ACH deposit count',
          'Current month Non-ACH deposit total',
          'Last Month ACH deposit count',
          'Last Month ACH deposit total',
          'Last Month Non-ACH deposit count',
          'Last Month Non-ACH deposit total',
          'Two Months Ago ACH deposit count',
          'Two Months Ago ACH deposit total',
          'Two Months Ago Non-ACH deposit count',
          'Two Months Ago Non-ACH deposit total',
          'Current month card debit transaction count',
          'Current month card debit transaction total',
          'Last month card debit transaction count',
          'Last month card debit transaction total',
          'Two Months ago card debit transaction count',
          'Two Months ago card debit transaction total'
        ]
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
          file: File.open(file_path),
          report: report
        ).process
      end

      private

      def file_name
        @file_name ||=
          "#{report.name}-#{generation_date.to_date}-#{Time.now.utc.to_i}"
      end

      def file_path
        @file_path ||= "#{Rails.root}/tmp/#{file_name}.csv"
      end
    end
  end
end
