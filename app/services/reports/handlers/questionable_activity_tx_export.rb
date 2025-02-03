# Account activity in csv format, from account opening date to current. (only real txs, so txs with a tp id.)
# Date of TX
# Amount
# TX original name
# TX location

require 'csv'

module Reports
  module Handlers
    class QuestionableActivityTxExport
      include ApplicationHelper
      REPORT_NAME = 'questionable_activity_tx_export'.freeze
      HEADERS = %w[Date Amount Name Location].freeze

      attr_reader :report, :account, :errors

      delegate :generation_date, to: :report

      def initialize(report: nil)
        @report = report
        @account =
          Account.find_by(id: report.params&.fetch('accountId', nil))
        @errors = []
      end

      def process
        if account.blank?
          err_msg = 'Could not generate report, Account not found'
          errors << {
            account: err_msg
          }
          Sentry.capture_message(
            err_msg,
            { id: report.id, params: report.params }
          )
          return false
        end

        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.current)
        else
          err_msg = 'Report could not finish processing'
          Sentry.capture_message(
            err_msg,
            { id: report.id }
          )
          errors << {
            report: err_msg
          }
          false
        end
      end

      def csv
        @csv ||=
          CSV.generate do |csv|
            csv << HEADERS
            # batch querying does not support order except
            # by id, so this is a workaround avoiding loading
            # all txs for a given account into memory
            ordered_tx_ids = account
                             .trans
                             .real
                             .order(created_at: :asc)
                             .pluck(:id)

            ordered_tx_ids.in_groups_of(1000, false) do |tx_ids|
              ::Tran.order(created_at: :asc).where(id: tx_ids).each do |tx|
                csv << [
                  tx.created_at.to_date.to_fs('%Y-%m-%d'),
                  cents_to_dollars_string(tx.amount_in_cents),
                  tx.original_name || tx.name,
                  tx.merchant_location
                ]
              end
            end
          end
      end

      private

      def upload_file
        SecureFiles::AdminReportUploader
          .new(file: temp_file, report:)
          .process
      end

      def temp_file
        @temp_file ||=
          Tempfile
          .new(
            "#{report.name}-#{generation_date.to_date}-#{Time.current.to_i}"
          )
          .tap { |file| file.write(csv) }
      end
    end
  end
end
