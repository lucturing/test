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
        @account ||=
          requester.accounts.find_by(id: OpenStruct.new(params).account_id)
      end

      def process
        return false unless account

        generate_csv_file
        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.current)
        else
          Sentry.capture_message(
            'Report could not finish processing',
            { id: report.id }
          )
        end
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          csv_data.map { |line| f << line.to_csv }
        end
      end

      def upload_file
        SecureFiles::UserCsvUploader.new(
          file: File.open(file_path),
          report:
        ).process
      end

      def user
        @user ||= requester.is_a?(User) ? requester : account.users.first
      end

      def trans
        @trans ||=
          Transactions::FilteredQuery
          .new(
            user:,
            account:,
            from: start_date,
            to: end_date,
            context: 'checking',
            ownership: :all
          )
          .transactions
          .where.not(amount_in_cents: 0)
          .includes(:category, :transfer, :goal, :card)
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
          'Via',
          'Notes'
        ]
      end

      def csv_data
        return @csv_data if @csv_data

        @csv_data = [headers]
        trans.find_each { |tx| @csv_data << trans_csv_row(tx) }
        @csv_data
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
          if tx.transfer && tx.transfer.creator.is_a?(User)
            if tx.transfer.recurring_transfer
              'Zeta recurring transfer'
            elsif tx.transfer.source.is_a?(BillPayment)
              if tx.transfer.source.bill
                'Zeta recurring payment'
              else
                "#{tx.transfer.creator.first_name.possessive} one-time payment"
              end
            else
              "#{tx.transfer.creator.first_name.possessive} one-time transfer"
            end
          elsif tx.check_deposit
            'Check'
          elsif tx.card
            "#{tx.card.user.first_name.possessive} #{tx.card.modality} card"
          else
            ''
          end

        amount_to_show =
          if tx.transfer&.internal_book?
            ''
          else
            cents_to_dollars_string(tx.amount_in_cents)
          end

        [
          tx.display_date,
          tx.name,
          tx.original_name || tx.name,
          tx.description,
          tx.category&.name || tx.original_category,
          spent_from,
          amount_to_show,
          via,
          tx.notes.pluck(:body).join('; ').gsub(',', ' ')
        ]
      end

      def file_name
        @file_name ||= "#{report.name}-#{report.id}-#{Time.current.to_i}"
      end

      def file_path
        @file_path ||= "#{Rails.root}/tmp/#{file_name}.csv"
      end
    end
  end
end
