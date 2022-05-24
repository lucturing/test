require 'csv'

module Reports
  module Handlers
    class UserTxDownload
      include MathHelper
      include ApplicationHelper

      EXPIRY_LIMIT = 60 * 60 * 24 * 7 # 7 days
      attr_reader :report

      delegate :start_date, :end_date, :params, :requester, to: :report

      def initialize(report: nil)
        @report = report
      end

      def account
        @account ||= requester.accounts.find_by(id: params[:account_id])
      end

      def process
        return false unless account
        generate_csv_file
        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.current)
        else
          Raven.capture_message(
              "report ##{report.id} could not finish processing"
            )
        end
      end
  
      def upload_file
  
      def trans
        @trans ||=
          account
            .trans
            .not_archived
            .where(display_date: start_date..end_date)
            .where.not(amount_in_cents: 0)
            .order(:occurred_at, :created_at)
      end
  
      def headers
        [
          'Date',
          'Vendor',
          'Vendor Long Name',
          'Description',
          'Category',
          'Spend From / Deposit To',
          'Amount',
          'Via'
        ]
      end
  
      def csv_data
        return @csv_data if @csv_data
        @csv_data = [headers]
        trans.find_each { |tx| @csv_data << trans_csv_row(tx) }
      end
  
      def trans_csv_row(tx)
        spent_from =
          if tx.goal
            "Goal: #{tx.goal&.nickname}"
          elsif tx.bill_payment
            "Bill: #{tx.bill_payment&.bill&.name}"
          else
            tx.account.nickname
          end
  
        via =
          if tx.card
            "#{tx.card.user.first_name.possessive} #{tx.card.modality} card"
          else
            ''
          end
  
        [
          tx.display_date,
          tx.name,
          tx.original_name || tx.name,
          tx.description,
          tx.category&.name || tx.original_category,
          spent_from,
          cents_to_dollars_string(tx.amount_in_cents),
          via
        ]
      end
    end
  end
end
